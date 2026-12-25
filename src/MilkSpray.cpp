#include "../include/MilkSpray.h"
#include <SKSE/SKSE.h>
#include <algorithm>
#include <cmath>
#include <mutex>
#include <ranges>
#include <unordered_map>

namespace MME::Spray
{
    namespace
    {
        using Point = RE::NiPoint3;
        using Node = RE::NiAVObject;
        using Source = RE::MagicSystem::CastingSource;
        using Pair = std::array<Point,2>;
        std::atomic_uint epoch{};
        std::atomic<float> streamSeconds{};
        std::atomic_bool busy{}, queued{};
        RE::SpellItem* impactSpell{};
        std::array<RE::SpellItem*,3> channels{};
        std::atomic_bool* logging{};
        std::mutex gate;
        std::unordered_map<unsigned,float> ready;

        float Now()
        {
            auto& data = RE::SkyrimVM::GetSingleton()->GetVMRuntimeData();
            const RE::BSSpinLockGuard lock(data.currentVMTimeLock);
            return static_cast<float>(data.currentVMMenuModeTime) * .001f;
        }

        Node* Find(Node* root, const char* name)
        {
            return root ? root->GetObjectByName(RE::BSFixedString(name)) : nullptr;
        }

        // The body may change when armor comes off. Keep only two weighted
        // surface points so subsequent frames follow physics without a mesh scan.
        struct Tip
        {
            RE::NiPointer<Node> bone;
            unsigned rank{}, index{};
            struct Joint { RE::NiPointer<Node> node; Point offset; float share; };
            std::array<Joint,4> joints{};
            unsigned count{};
            Point World() const
            {
                if (!count) return bone->world.translate;
                Point point{};
                for (unsigned i = 0; i < count; ++i) {
                    const auto& j = joints[i];
                    point += (j.node->world * j.offset) * j.share;
                }
                return point;
            }
        };

        // Skyrim stores four half-precision skin weights per vertex.
        float Weight(const std::uint8_t* row, unsigned k)
        {
            std::uint16_t bits;
            std::memcpy(&bits,row+2*k,2);
            if (bits < 0x400 || bits > 0x3c00) return 0.f;
            return std::bit_cast<float>((static_cast<unsigned>(bits)+0x1c000u)<<13);
        }

        // Each side has its own peak weight. Find the front of that cluster in
        // the unposed body, then follow the same joints as the skin in motion.
        void Surface(RE::NiSkinInstance& skin, unsigned i, unsigned rank, Tip& tip)
        {
            auto& mesh = *skin.skinPartition;
            auto& first = mesh.partitions[0];
            if (!first.buffData || !first.buffData->rawVertexData) return;
            using V = RE::BSGraphics::Vertex;
            const auto desc = first.vertexDesc;
            const auto stride = (std::bit_cast<std::uint64_t>(desc) & 15u) * 4u;
            const auto weights = desc.GetAttributeOffset(V::VA_SKINNING);
            if (!desc.HasFlag(V::VF_SKINNED) || weights < 12 || weights + 12 > stride ||
                (!desc.HasFlag(V::VF_FULLPREC) && desc.GetAttributeOffset(V::VA_TEXCOORD0) < 12)) return;

            struct Vertex { Point pos; unsigned id; float weight; };
            std::vector<Vertex> cap;
            float peak = 0.f;
            const auto* row = first.buffData->rawVertexData;
            for (unsigned v = 0; v < mesh.vertexCount; ++v, row += stride) {
                for (unsigned k = 0; k < 4; ++k) {
                    if (row[weights+8+k] != i) continue;
                    const auto w = Weight(row+weights,k);
                    if (w < .2f || w < peak*.90f) break;
                    Point p{};
                    std::memcpy(&p,row,sizeof(p));
                    if (!(p.SqrLength() < 1.e6f)) break;
                    cap.push_back({p,v,w});
                    if (w > peak) peak = w;
                    break;
                }
            }
            Point center{};
            unsigned size = 0;
            for (auto& v : cap) {
                if (v.weight < peak*.90f) continue;
                center += v.pos;
                ++size;
            }
            if (size < 4) return;
            center /= static_cast<float>(size);
            const auto anchor = skin.skinData->GetBoneDataSkinToBone(i).Invert().translate;
            if ((center-anchor).SqrLength() > 1600.f) return;
            // Body meshes often omit normals. Favor the center of the exposed
            // surface over a seam, independent of which way the actor faces.
            const Vertex* best = nullptr;
            float depth = -1.e6f;
            for (auto& v : cap) {
                if (v.weight < peak*.90f) continue;
                const auto delta = v.pos-center;
                const float score = delta.y - .20f*delta.SqrLength();
                if (score > depth) {
                    best = &v;
                    depth = score;
                }
            }
            if (!best) return;
            Tip candidate{};
            candidate.rank = rank;
            candidate.bone.reset(skin.bones[i]);
            candidate.index = best->id;
            row = first.buffData->rawVertexData + best->id*stride + weights;
            float total = 0.f;
            for (unsigned k = 0; k < 4; ++k) {
                const auto b = row[8+k];
                const float w = Weight(row,k);
                if (!w || b >= skin.skinData->GetBoneCount() || !skin.bones[b]) continue;
                auto& j = candidate.joints[candidate.count++];
                j.node.reset(skin.bones[b]);
                j.offset = skin.skinData->GetBoneDataSkinToBone(b) * best->pos;
                j.share = w;
                total += w;
            }
            if (total < .95f || total > 1.05f) return;
            for (auto& j : candidate.joints) j.share /= total;
            tip = std::move(candidate);
        }

        void Fit(Node* part, std::array<Tip,2>& tips)
        {
            if (!part || part->GetAppCulled()) return;
            if (auto* branch = part->AsNode()) {
                for (auto& child : branch->GetChildren()) Fit(child.get(), tips);
                return;
            }
            auto* geo = part->AsGeometry();
            if (!geo) return;
            auto* skin = geo->GetGeometryRuntimeData().skinInstance.get();
            if (!skin || !skin->bones || !skin->skinData || !skin->skinPartition) return;
            auto& mesh = *skin->skinPartition;
            if (!mesh.numPartitions || mesh.vertexCount > 150000 || !mesh.vertexCount) return;
            for (unsigned i = 0; i < skin->skinData->GetBoneCount() && i < 256; ++i) {
                auto* bone = skin->bones[i];
                if (!bone) continue;
                const std::string_view name = bone->name.c_str();
                const bool left = name == "L Breast03" || name == "NPC L Breast";
                if (!left && name != "R Breast03" && name != "NPC R Breast") continue;
                auto& tip = tips[left ? 0 : 1];
                const unsigned rank = name.ends_with("03") ? 3 : 2;
                if (tip.rank < rank) Surface(*skin,i,rank,tip);
            }
        }

        struct Stream
        {
            RE::ActorHandle actor;
            RE::SpellItem* channel{};
            RE::NiPointer<Node> body, root;
            std::array<Tip,2> tips{};
            RE::ProjectileHandle shot;
            RE::ProjectileHandle second;
            float nextCheck{};
            Pair points{};
            RE::NiPointer<Node> mesh, left, right;
            float searchAt{};
            unsigned frames{}, hits{};
            bool trace{}, valid{};
            float start{}, sample{}, meter{};

            bool Locate(RE::Actor* a)
            {
                const auto& biped = a->GetBiped(false);
                auto* part = biped ? biped->objects[RE::BIPED_OBJECTS::kBody].partClone.get() : nullptr;
                auto* tree = a->Get3D(false);
                if (!tree) return false;
                if (part != body.get() || tree != root.get()) {
                    root.reset(tree);
                    body.reset(part);
                    tips = {};
                    Fit(part,tips);
                    for (unsigned i=0; i<2; ++i) {
                        auto& tip = tips[i];
                        if (!tip.bone) {
                            tip.bone.reset(Find(tree,i ? "R Breast03" : "L Breast03"));
                            if (!tip.bone) tip.bone.reset(Find(tree,i ? "NPC R Breast" : "NPC L Breast"));
                            if (tip.bone) tip.rank = 1;
                            else tip.bone.reset(Find(tree,i ? "BreastMagic R" : "BreastMagic L"));
                        }
                    }
                    if (trace) SKSE::log::info("[Spray] {:08X} fit {}:{} / {}:{} body={}", a->GetFormID(),
                        tips[0].rank,tips[0].index,tips[1].rank,tips[1].index,part ? part->name.c_str() : "-");
                }
                if (!tips[0].bone || !tips[1].bone) return false;
                for (unsigned i=0; i<2; ++i) {
                    points[i] = tips[i].World();
                    if (!(points[i].GetDistance(a->GetPosition()) < 200.f*a->GetScale())) return false;
                }
                return true;
            }

            bool Match(RE::Projectile* projectile, RE::Actor* a) const
            {
                if (!projectile) return false;
                auto& data = projectile->GetProjectileRuntimeData();
                return data.spell == channel && data.shooter.get().get() == a;
            }

            RE::NiPointer<RE::Projectile> Shot(RE::Actor* a)
            {
                auto current = shot.get();
                if (Match(current.get(),a) && current->Get3D()) return current;
                auto* m = RE::Projectile::Manager::GetSingleton();
                if (!m) return {};
                std::vector<RE::ProjectileHandle> handles;
                {
                    const RE::BSSpinLockGuard lock(m->projectileLock);
                    for (const auto* list : { &m->unlimited, &m->limited, &m->pending })
                        for (auto h : *list) handles.push_back(h);
                }
                for (auto h : std::views::reverse(handles)) {
                    auto p = h.get();
                    if (Match(p.get(),a) && p->Get3D()) {
                        shot = h;
                        return p;
                    }
                }
                return {};
            }

            void Align(RE::Actor* a, float now)
            {
                ++frames;
                valid = Locate(a);
                if (!valid) return;
                if (now < searchAt) return;
                auto p = Shot(a);
                auto* model = p ? p->Get3D() : nullptr;
                if (!model && now-start > .5f) searchAt = now+.10f;
                if (model != mesh.get()) {
                    mesh.reset(model);
                    left.reset(Find(model, "pMilkStream-Emitter"));
                    right.reset(Find(model, "pFluidDrops-Emitter"));
                }
                auto* l = left.get();
                auto* r = right.get();
                const bool log = trace && logging->load() && now >= sample;
                if (log) {
                    sample = now + (hits ? 2.5f : .5f);
                    auto* head = Find(root.get(),"NPC Head [Head]");
                    SKSE::log::info("[Spray] {:08X} t={:.2f} shot={:08X} src={} model={} nodes={}/{} z={:.1f}/{:.1f} head={:.1f} span={:.1f}",
                        a->GetFormID(),now-start,p?p->GetFormID():0,p?static_cast<int>(p->GetProjectileRuntimeData().castingSource):-1,
                        model?model->name.c_str():"-",l!=nullptr,r!=nullptr,points[0].z,points[1].z,head?head->world.translate.z:0.f,points[0].GetDistance(points[1]));
                }
                if (!l || !r || !l->parent || !r->parent) return;
                if (!hits) sample = now;
                ++hits;
                // Each player projectile carries the paired NPC mesh.
                // Align both emitters to the hand that actually fired it.
                if (a->IsPlayerRef() && Hands(nullptr,a,channel) == 3) {
                    auto other = second.get();
                    if ((!Match(other.get(),a) || other == p) && now >= nextCheck) {
                        nextCheck = now+.1f;
                        auto* manager = RE::Projectile::Manager::GetSingleton();
                        if (manager) {
                            std::vector<RE::ProjectileHandle> candidates;
                            {
                                const RE::BSSpinLockGuard guard(manager->projectileLock);
                                for (const auto* list : { &manager->unlimited, &manager->limited, &manager->pending })
                                    for (auto h : *list) candidates.push_back(h);
                            }
                            for (auto h : std::views::reverse(candidates)) {
                                auto candidate = h.get();
                                if (Match(candidate.get(),a) && candidate != p &&
                                    candidate->GetProjectileRuntimeData().castingSource != p->GetProjectileRuntimeData().castingSource) {
                                    second = h;
                                    other = candidate;
                                    break;
                                }
                            }
                        }
                    }
                    if (Match(other.get(),a) && other != p) {
                        const auto side = other->GetProjectileRuntimeData().castingSource == Source::kLeftHand ? 0 : 1;
                        for (auto name : {"pMilkStream-Emitter","pFluidDrops-Emitter"}) {
                            auto* emitter = Find(other->Get3D(),name);
                            if (!emitter || !emitter->parent || emitter->parent->world.scale < .001f) continue;
                            emitter->local.translate = emitter->parent->world.Invert() * points[side];
                            RE::NiUpdateData data{};
                            emitter->Update(data);
                        }
                    }
                }
                const auto before = l->world.translate.GetDistance(points[0]);
                const auto hand = a->IsPlayerRef() ? (p->GetProjectileRuntimeData().castingSource == Source::kLeftHand ? 1 : 2) : 3;
                if (hand == 1) points[1] = points[0];
                if (hand == 2) points[0] = points[1];
                unsigned i=0;
                for (auto* node : {l,r}) {
                    if (node->parent->world.scale < .001f) return;
                    node->local.translate = node->parent->world.Invert() * points[i++];
                    RE::NiUpdateData data{};
                    node->Update(data);
                }
                if (log) SKSE::log::info("[Spray] gap prior={:.2f} actual={:.2f}/{:.2f} L=({:.2f},{:.2f},{:.2f}) R=({:.2f},{:.2f},{:.2f}) frames={}/{}",before,
                    l->world.translate.GetDistance(points[0]),r->world.translate.GetDistance(points[1]),
                    points[0].x,points[0].y,points[0].z,points[1].x,points[1].y,points[1].z,hits,frames);
            }
        };

        std::unordered_map<RE::FormID,Stream> streams;
        struct Check { RE::ActorHandle victim; float until; };
        std::vector<Check> checks;

        // Begin at release even if the Papyrus cast event is waiting in the queue.
        struct Release final : RE::BSTEventSink<RE::TESSpellCastEvent>
        {
            RE::BSEventNotifyControl ProcessEvent(const RE::TESSpellCastEvent* e, RE::BSTEventSource<RE::TESSpellCastEvent>*) override
            {
                if (e && e->object) {
                    for (auto* spell : channels) {
                        if (spell && spell->GetFormID() == e->spell) {
                            Track(nullptr,e->object->As<RE::Actor>(),spell,logging->load());
                            break;
                        }
                    }
                }
                return RE::BSEventNotifyControl::kContinue;
            }
        } release;

        struct Driver final : RE::BSTEventSink<RE::InputEvent*>
        {
            RE::BSEventNotifyControl ProcessEvent(RE::InputEvent* const*, RE::BSTEventSource<RE::InputEvent*>*) override
            {
                if (busy && !queued.exchange(true)) {
                    SKSE::GetTaskInterface()->AddTask([generation = epoch.load()] {
                        if (epoch == generation && !RE::UI::GetSingleton()->GameIsPaused()) {
                            const float now = Now();
                            std::erase_if(streams,[now](auto& item) {
                                auto& s = item.second;
                                auto a = s.actor.get();
                                if (!a || a->IsDead() || !a->IsCasting(s.channel)) return true;
                                if (a->IsPlayerRef() && s.channel == channels[0]) {
                                    // Bill active hands at frame cadence, independent of Papyrus scheduling.
                                    const auto hands = Hands(nullptr,a.get(),s.channel);
                                    const float dt = std::clamp(now-s.meter,0.f,.1f);
                                    streamSeconds.fetch_add(dt*(hands == 3 ? 2.f : 1.f));
                                    s.meter = now;
                                }
                                s.Align(a.get(),now);
                                return false;
                            });
                            std::erase_if(checks,[now](auto& check) {
                                auto target = check.victim.get();
                                if (!target) return true;
                                const bool stagger = target->AsActorState()->IsStaggered() || target->IsStaggering();
                                if (!stagger && now < check.until) return false;
                                SKSE::log::info("[Spray] stagger observed {:08X} {}",target->GetFormID(),stagger);
                                return true;
                            });
                            busy = !streams.empty() || !checks.empty();
                        }
                        queued = false;
                    });
                }
                return RE::BSEventNotifyControl::kContinue;
            }
        } driver;
    }

    void Initialize(std::atomic_bool& trace)
    {
        auto* files = RE::TESDataHandler::GetSingleton();
        if (!files || !files->LookupModByName("MMESprayTest.esp")) return;
        impactSpell = files->LookupForm<RE::SpellItem>(0x826,"MMESprayTest.esp");
        if (!impactSpell || impactSpell->effects.empty() || !impactSpell->effects[0]) {
            impactSpell = nullptr;
            SKSE::log::warn("[Spray] missing impact spell. Reinstall the matching overlay.");
        }
        logging = &trace;
        channels = { files->LookupForm<RE::SpellItem>(0x804,"MMESprayTest.esp"),
                     files->LookupForm<RE::SpellItem>(0x821,"MMESprayTest.esp"),
                     files->LookupForm<RE::SpellItem>(0x822,"MMESprayTest.esp") };
        if (auto* events = RE::ScriptEventSourceHolder::GetSingleton()) events->AddEventSink(&release);
        if (auto* input = RE::BSInputDeviceManager::GetSingleton()) input->AddEventSink(&driver);
    }

    void Reset()
    {
        ++epoch;
        streamSeconds = 0.f;
        busy = false;
        streams.clear();
        checks.clear();
        std::scoped_lock lock(gate);
        ready.clear();
    }

    bool Origin(RE::Actor* actor, Point& point)
    {
        const auto it = streams.find(actor->GetFormID());
        if (it == streams.end() || !it->second.valid) {
            // A last patch may land one frame after the projectile disappears.
            auto* root = actor->Get3D(false);
            auto* l = Find(root,"BreastMagic L");
            auto* r = Find(root,"BreastMagic R");
            if (!l || !r) return false;
            point = (l->world.translate+r->world.translate)*.5f;
            return true;
        }
        const auto& p = it->second.points;
        point = (p[0]+p[1])*.5f;
        return true;
    }

    void Track(RE::StaticFunctionTag*, RE::Actor* caster, RE::SpellItem* spell, bool trace)
    {
        if (!caster || !logging || (spell && std::ranges::find(channels,spell)==channels.end())) return;
        SKSE::GetTaskInterface()->AddTask([actor=caster->GetHandle(),spell,trace,generation=epoch.load()] {
            if (generation != epoch) return;
            auto a = actor.get();
            if (!a) return;
            const auto id = a->GetFormID();
            if (!spell) {
                streams.erase(id);
                return;
            }
            if (auto it = streams.find(id); it != streams.end() && it->second.channel == spell) return;
            auto& s = streams.insert_or_assign(id,Stream{}).first->second;
            s.actor = actor;
            s.channel = spell;
            s.trace = trace;
            s.start = Now();
            s.meter = s.start;
            s.Align(a.get(),s.start);
            busy = true;
        });
    }

    // Aim once from the chest. The engine still resolves cover and the first collision.
    void Lance(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* target, bool trace)
    {
        if (!caster || !target || caster == target || caster->IsPlayerRef()) return;
        SKSE::GetTaskInterface()->AddTask([source=caster->GetHandle(), victim=target->GetHandle(), trace, generation=epoch.load()] {
            if (generation != epoch) return;
            const auto a = source.get(), b = victim.get();
            if (!a || !b || a->IsDead() || b->IsDead() || b->IsChild() || !a->IsHostileToActor(b.get())) return;
            auto* chest = Find(a->Get3D(false),"BreastMagic L");
            auto* aim = Find(b->Get3D(false),"NPC Spine2 [Spn2]");
            if (!chest || !b->Get3D(false)) return;
            auto end = b->GetPosition();
            end.z += b->GetHeight()*.55f;
            if (aim) end = aim->world.translate;
            auto start = chest->world.translate;
            const auto diff = end - start;
            const float range = diff.Length();
            if (!(range > 0.f && range <= 6400.f)) return;
            auto* files = RE::TESDataHandler::GetSingleton();
            auto* spell = files->LookupForm<RE::SpellItem>(0x82A,"MMESprayTest.esp");
            auto* projectile = files->LookupForm<RE::BGSProjectile>(0x82B,"MMESprayTest.esp");
            if (!spell || !projectile) return;
            const RE::Projectile::ProjectileRot angles{ -std::atan2(diff.z,std::hypot(diff.x,diff.y)), std::atan2(diff.x,diff.y) };
            RE::Projectile::LaunchData data(projectile,a.get(),start,angles);
            data.spell = spell;
            data.castingSource = Source::kLeftHand;
            data.useOrigin = true;
            data.autoAim = false;
            RE::ProjectileHandle shot{};
            RE::Projectile::Launch(&shot,data);
            if (trace && logging && logging->load())
                SKSE::log::info("[Milk Lance] {:08X} -> {:08X} range={:.1f} shot={:08X}",a->GetFormID(),b->GetFormID(),range,shot.native_handle());
        });
    }

    float TakeSeconds(RE::StaticFunctionTag*)
    {
        return streamSeconds.exchange(0.f);
    }

    int Hands(RE::StaticFunctionTag*, RE::Actor* actor, RE::SpellItem* spell)
    {
        if (!actor || !spell) return 0;
        int mask = 0;
        for (auto source : { Source::kLeftHand, Source::kRightHand }) {
            auto* hand = actor->GetMagicCaster(source);
            if (hand && hand->currentSpell == spell && hand->state == RE::MagicCaster::State::kCasting)
                mask |= source == Source::kLeftHand ? 1 : 2;
        }
        return mask;
    }

    // One reservation per victim, even when multiple Maids hit at once.
    float Impact(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* target, int delay, bool trace)
    {
        if (!caster || !target || caster == target || !impactSpell || impactSpell->effects.empty() ||
            delay < 5 || delay > 60 || delay%5) return 1.f;
        trace = trace && logging && logging->load();
        const bool friendly = !target->IsHostileToActor(caster);
        if (friendly && (caster->IsInCombat() || target->IsInCombat())) return 1.f;
        const auto victim = target->GetHandle();
        const auto id = victim.native_handle();
        const auto now = Now();
        {
            std::scoped_lock lock(gate);
            std::erase_if(ready,[now](const auto& item) { return item.second <= now; });
            if (const auto it = ready.find(id); it != ready.end()) {
                if (trace) SKSE::log::info("[Spray] stagger cooling {:08X} {:.2f}s",target->GetFormID(),it->second-now);
                return it->second-now;
            }
            ready.emplace(id,now+delay);
        }
        SKSE::GetTaskInterface()->AddTask([source=caster->GetHandle(),victim,friendly,trace,generation=epoch.load()]{
            if (generation != epoch) return;
            const auto a = source.get(), b = victim.get();
            if (!a || !b || b->IsDead() || b->IsChild() || !b->Is3DLoaded() || friendly == b->IsHostileToActor(a.get()) ||
                (friendly && (a->IsInCombat() || b->IsInCombat())) ||
                b->IsInKillMove() || b->IsInRagdollState() || b->IsStaggering()) return;
            const auto* state = b->AsActorState();
            if (!state || (state->GetLifeState() != RE::ACTOR_LIFE_STATE::kAlive && !state->IsReanimated()) ||
                b->IsOnMount() || b->GetCurrentScene() || state->IsStaggered() ||
                state->GetKnockState() != RE::KNOCK_STATE_ENUM::kNormal ||
                state->GetSitSleepState() != RE::SIT_SLEEP_STATE::kNormal) return;
            RE::MagicTarget::AddTargetData hit{};
            hit.caster = a.get();
            hit.magicItem = impactSpell;
            hit.effect = impactSpell->effects[0];
            hit.magnitude = hit.effect->effectItem.magnitude;
            hit.power = 1.f;
            hit.castingSource = Source::kInstant;
            hit.explosionPoint = a->GetPosition();
            const bool applied = b->AsMagicTarget()->AddTarget(hit);
            if (trace) {
                SKSE::log::info("[Spray] stagger {:08X} -> {:08X} applied={}",a->GetFormID(),b->GetFormID(),applied);
                checks.push_back({victim,Now()+.75f});
                busy = true;
            }
        });
        return static_cast<float>(delay);
    }
}
