#include "../include/MilkSpray.h"
#include "../include/BlastPose.h"
#include "../include/PlayerCasting.h"
#include <SKSE/SKSE.h>
#include <RE/C/CombatController.h>
#include <RE/C/CombatInventory.h>
#include <RE/E/ExtraLeveledCreature.h>
#include <RE/E/ExtraLocationRefType.h>
#include <RE/B/bhkPickData.h>
#include <RE/B/bhkWorld.h>
#include <RE/T/TESHavokUtilities.h>
#include <algorithm>
#include <chrono>
#include <cmath>
#include <deque>
#include <mutex>
#include <random>
#include <ranges>
#include <unordered_map>

// Windows also defines GetObject, used below by Skyrim's default equipment slots.
#ifdef GetObject
#undef GetObject
#endif

namespace MME::Spray
{
    namespace { struct Stream; }
    struct Contact
    {
        RE::NiPoint3 point;
        RE::Actor* actor{};
        RE::FormID reference{};
        int layer{};
    };
    struct Crosshair
    {
        Contact contact{};
        float distance{};
        bool ready{};
    };
    static RE::ActorHandle ResolveHit(RE::Actor*, RE::Actor*, float, bool, int hand = 0, Stream* burst = nullptr, Crosshair* view = nullptr);

    namespace
    {
        using Point = RE::NiPoint3;
        using Node = RE::NiAVObject;
        using Source = RE::MagicSystem::CastingSource;
        using Pair = std::array<Point,2>;
        std::atomic_uint epoch{};
        HandMeter meter;
        using Frames = SprayFrames<RE::ActorHandle>;
        Frames frames;
        std::mutex meterGate;
        std::atomic_bool busy{}, queued{};
        RE::SpellItem* impactSpell{};
        RE::SpellItem* fearSpell{};
        RE::BGSListForm* bosses{};
        RE::BGSListForm* chiefs{};
        RE::SpellItem* npcLance{};
        RE::SpellItem* playerLance{};
        RE::BGSEquipSlot* rightHand{};
        RE::TESCombatStyle* mageStyle{};
        RE::BGSKeyword* mageTarget{};
        RE::BGSKeyword* nearOrder{};
        RE::BGSKeyword* farOrder{};
        std::array<RE::SpellItem*,4> channels{};
        std::atomic_bool* logging{};
        std::mutex gate;
        std::unordered_map<unsigned,float> ready;
        struct FearRoll
        {
            int serial{};
            RE::ActorHandle victim{};
            int result{};
        };
        std::unordered_map<unsigned,FearRoll> fearRolls;
        float lastFearAt{-1.f};
        enum class KnockStage { Done, Checking, Ready, Pushed };
        struct KnockRoll
        {
            int serial{};
            int kind{};
            RE::ActorHandle victim{};
            KnockStage stage{};
            float expires{};
        };
        std::unordered_map<unsigned,KnockRoll> knockRolls;
        float lastSlipAt{-1.f};
        std::atomic_bool reacting{};
        void TickReactions(float now);
        void ClearReactions();
        // Guarded by gate. Keep confirmation times so a slider change applies
        // to the next shot, regardless of which caster made the last one.
        constexpr int maxBlastCooldown = 300;
        std::unordered_map<unsigned,float> lastBlastAt;
        float nextBlastPrune{};

        float KnockWait(int kind, unsigned victim, float now, int cooldown)
        {
            if (!cooldown) return 0.f;
            float last = lastSlipAt;
            if (kind == 9) {
                const auto it = lastBlastAt.find(victim);
                if (it == lastBlastAt.end()) return 0.f;
                last = it->second;
            }
            return last < 0.f ? 0.f : cooldown - (now - last);
        }
        std::mutex aimGate;
        std::unordered_map<int,int> shots;
        int nextShot{};
        bool shotAlarm{};
        struct ProbeResult
        {
            RE::ActorHandle target{};
            float queuedAt{};
            bool done{};
            int blastHand{};
            int partner{};
        };
        std::unordered_map<int,ProbeResult> probes;
        std::deque<int> blastTickets;
        int nextProbe{};
        bool probeAlarm{};

        // Use the paused game clock so opening a menu never draws milk.
        std::uint32_t PlayingTime()
        {
            auto& data = RE::SkyrimVM::GetSingleton()->GetVMRuntimeData();
            const RE::BSSpinLockGuard lock(data.currentVMTimeLock);
            return data.currentVMTime;
        }

        int Side(Source source)
        {
            return source == Source::kLeftHand ? 1 : source == Source::kRightHand ? 2 : 0;
        }

        struct CastingHands
        {
            int mask{};
            bool merged{};
        };

        CastingHands PlayerCast(RE::Actor* actor, RE::SpellItem* spell, bool releasing = false)
        {
            CastingHands result;
            if (!actor || !spell) return result;
            using Slot = RE::Actor::SlotTypes;
            const auto& casters = actor->GetActorRuntimeData().magicCasters;
            for (auto slot : { Slot::kLeftHand, Slot::kRightHand }) {
                const auto* hand = casters[slot];
                if (!hand || hand->currentSpell != spell ||
                    (!releasing && hand->state != RE::MagicCaster::State::kCasting)) continue;
                result.mask |= slot == Slot::kLeftHand ? 1 : 2;
                if (hand->GetIsDualCasting()) return {3,true};
            }
            return result;
        }

        std::vector<RE::ProjectileHandle> Projectiles()
        {
            std::vector<RE::ProjectileHandle> handles;
            if (auto* m = RE::Projectile::Manager::GetSingleton()) {
                const RE::BSSpinLockGuard lock(m->projectileLock);
                for (const auto* list : { &m->unlimited, &m->limited, &m->pending })
                    for (auto h : *list) handles.push_back(h);
            }
            return handles;
        }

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

        struct FrameOrigins
        {
            Pair points{};
            bool ready{};
        };

        struct Stream
        {
            RE::ActorHandle actor;
            RE::SpellItem* channel{};
            RE::NiPointer<Node> body, root;
            std::array<Tip,2> tips{};
            RE::ProjectileHandle shot;
            int nozzles{};  // Zero keeps NPC and Milk Show projectiles paired.
            RE::NiPointer<Node> hiddenStrip;
            Pair handAim{};
            std::array<float,2> handAimUntil{};
            Point aim{};
            float aimUntil{};
            float nextTrace{};
            RE::FormID lastHit{};
            Pair points{};
            RE::NiPointer<Node> mesh, left, right;
            float searchAt{};
            unsigned frames{}, hits{};
            bool trace{}, valid{};
            float start{}, sample{};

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
                return data.spell == channel && data.shooter.get().get() == a &&
                    (!nozzles || nozzles == 3 || Side(data.castingSource) == nozzles);
            }

            RE::NiPointer<RE::Projectile> Shot(RE::Actor* a)
            {
                auto current = shot.get();
                if (Match(current.get(),a) && current->Get3D()) return current;
                if (shot.native_handle() && (channel == playerLance || channel == npcLance)) return {};  // Never steal a newer burst.
                const auto handles = Projectiles();
                for (auto h : std::views::reverse(handles)) {
                    auto p = h.get();
                    if (Match(p.get(),a) && p->Get3D()) {
                        shot = h;
                        return p;
                    }
                }
                return {};
            }

            // Blast keeps the engine release handle for hitscan. Only the two
            // initially hidden mesh halves move, along the original shot rays.
            float flightSpeed{ 2500.f };
            float flightStart{ -1.f };
            int visibleHands{ 3 };
            void HideBlast()
            {
                for (auto* node : {left.get(),right.get()})
                    if (node) node->SetAppCulled(true);
            }

            bool FlyBlast(RE::Actor* a, float now)
            {
                ++frames;
                auto p = Shot(a);
                auto* model = p ? p->Get3D() : nullptr;
                if (!model) return !hits && now - start < .4f;
                if (model != mesh.get()) {
                    mesh.reset(model);
                    left.reset(Find(model,"MME Blast L"));
                    right.reset(Find(model,"MME Blast R"));
                    if (!left || !right) {
                        SKSE::log::warn("[Milk Blast] missing bolt nodes for {:08X}",a->GetFormID());
                        return false;
                    }
                }
                if (flightStart < 0.f) {
                    if (!valid && !Locate(a)) {
                        // Custom skeletons may only expose the engine's launch point.
                        points.fill(p->GetPosition());
                    }
                    if (!nozzles && aimUntil <= 0.f) {
                        aim = p->GetPosition() + model->world.rotate.GetVectorY() * 6400.f;
                        aimUntil = start + 2.f;
                    }
                    flightStart = now;
                    if (auto* base = p->GetBaseObject()->As<RE::BGSProjectile>()) flightSpeed = base->data.speed;
                    if (trace && logging->load())
                        SKSE::log::info("[Milk Blast] visual actor={:08X} mask={} speed={}",a->GetFormID(),nozzles,flightSpeed);
                }
                ++hits;
                bool visible = false;
                for (unsigned i = 0; i < 2; ++i) {
                    auto* node = i ? right.get() : left.get();
                    node->SetAppCulled(true);
                    if (!(visibleHands & (1 << i))) continue;
                    if (!node->parent || node->parent->world.scale < .001f) continue;
                    const auto origin = points[i];
                    if (nozzles && handAimUntil[i] <= 0.f) continue;
                    auto forward = (nozzles ? handAim[i] : aim) - origin;
                    const float range = forward.Unitize();
                    const auto pose = BlastPose(now - flightStart,6400.f,flightSpeed);
                    if (pose.scale <= 0.f) continue;
                    const auto side = forward.UnitCross(std::abs(forward.z) < .999f ? Point(0,0,1) : Point(1,0,0));
                    const auto up = side.Cross(forward);
                    const RE::NiMatrix3 rotation(
                        Point(side.x,forward.x,up.x),
                        Point(side.y,forward.y,up.y),
                        Point(side.z,forward.z,up.z));
                    const auto& parent = node->parent->world;
                    node->local.translate = parent.Invert() * (origin + forward * pose.tip);
                    node->local.rotate = parent.rotate.Transpose() * rotation;
                    node->local.scale = pose.scale / parent.scale;
                    node->SetAppCulled(false);
                    RE::NiUpdateData data{};
                    node->Update(data);
                    if (hits == 1 && trace && logging->load())
                        SKSE::log::info("[Milk Blast] bolt shot={:08X} side={} range={:.1f} hidden={}/{} tipError={:.2f}",
                            shot.native_handle(),i,range,node->GetAppCulled(),model->GetAppCulled(),
                            node->world.translate.GetDistance(origin + forward * pose.tip));
                    visible = true;
                }
                return visible;
            }

            void Align(RE::Actor* a, float now, FrameOrigins* shared = nullptr)
            {
                ++frames;
                // The player's body and pose are identical for all shots in this update.
                if (shared && shared->ready) {
                    points = shared->points;
                    valid = true;
                } else {
                    valid = Locate(a);
                    if (valid && shared) *shared = {points,true};
                }
                if (!valid) return;
                if (now < searchAt) return;
                auto p = Shot(a);
                auto* model = p ? p->Get3D() : nullptr;
                if (!model && now-start > .5f) searchAt = now+.10f;
                if (model != mesh.get()) {
                    mesh.reset(model);
                    left.reset(Find(model, "pMilkStream-Emitter"));
                    right.reset(Find(model, "pFluidDrops-Emitter"));
                    if (nozzles == 1 || nozzles == 2)
                        hiddenStrip.reset(Find(model,nozzles == 1 ? "pFluidDrops" : "pMilkStream"));
                }
                // The visibility controller may restore the unused strip each frame.
                if (hiddenStrip) hiddenStrip->SetAppCulled(true);
                auto* l = left.get();
                auto* r = right.get();
                const bool log = trace && logging->load() && now >= sample;
                if (log) {
                    sample = now + (hits ? 2.5f : .5f);
                    auto* head = Find(shared ? a->Get3D(false) : root.get(),"NPC Head [Head]");
                    SKSE::log::info("[Spray] {:08X} t={:.2f} shot={:08X} src={} model={} nodes={}/{} z={:.1f}/{:.1f} head={:.1f} span={:.1f}",
                        a->GetFormID(),now-start,p?p->GetFormID():0,p?static_cast<int>(p->GetProjectileRuntimeData().castingSource):-1,
                        model?model->name.c_str():"-",l!=nullptr,r!=nullptr,points[0].z,points[1].z,head?head->world.translate.z:0.f,points[0].GetDistance(points[1]));
                }
                if (!l || !r || !l->parent || !r->parent) return;
                if (!hits) sample = now;
                ++hits;
                // If a replacement mesh lacks the strip name, overlap the two
                // emitters at the active side instead of leaking from the other.
                const auto before = l->world.translate.GetDistance(points[0]);
                unsigned i = 0;
                for (auto* node : { l, r }) {
                    if (node->parent->world.scale < .001f) return;
                    const unsigned side = nozzles == 1 ? 0u : nozzles == 2 ? 1u : i;
                    ++i;
                    const auto origin = points[side];
                    node->local.translate = node->parent->world.Invert() * origin;
                    auto forward = (nozzles ? handAim[side] : aim) - origin;
                    if (now <= (nozzles ? handAimUntil[side] : aimUntil) && forward.Unitize() > 8.f && std::abs(forward.z) < .999f) {
                        const auto rightAxis = forward.UnitCross(Point(0,0,1));
                        const auto down = forward.Cross(rightAxis);
                        const RE::NiMatrix3 rotation(
                            Point(rightAxis.x,down.x,forward.x),
                            Point(rightAxis.y,down.y,forward.y),
                            Point(rightAxis.z,down.z,forward.z));
                        node->local.rotate = node->parent->world.rotate.Transpose() * rotation;
                    }
                    RE::NiUpdateData data{};
                    node->Update(data);
                }
                if (log) SKSE::log::info("[Spray] gap prior={:.2f} actual={:.2f}/{:.2f} L=({:.2f},{:.2f},{:.2f}) R=({:.2f},{:.2f},{:.2f}) frames={}/{}",before,
                    l->world.translate.GetDistance(points[nozzles == 2 ? 1 : 0]),r->world.translate.GetDistance(points[nozzles == 1 ? 0 : 1]),
                    points[0].x,points[0].y,points[0].z,points[1].x,points[1].y,points[1].z,hits,frames);
            }
        };

        std::unordered_map<RE::FormID,Stream> streams;
        std::array<Stream,2> jets;
        std::array<RE::ActorHandle,2> lastJetHit;
        std::array<Frames::Hit,2> liveHits;
        SprayClock flow;
        bool listening{};
        bool trackingPlayer{};

        Stream* Jet(int hand)
        {
            if (hand && (jets[0].nozzles & hand)) return &jets[0];
            if (hand && (jets[1].nozzles & hand)) return &jets[1];
            return nullptr;
        }

        void CaptureFrame(RE::Actor* player, int mask)
        {
            const auto now = PlayingTime();
            if (!listening) {
                std::scoped_lock lock(meterGate);
                if (!meter.active && mask) meter = {};
                meter.Update(now,mask);
                return;
            }
            const int prior = flow.active;
            const auto slice = flow.Step(now,mask);
            if (!slice.serial) return;
            const bool trace = logging->load();
            using Clock = std::chrono::steady_clock;
            const auto begin = trace ? Clock::now() : Clock::time_point{};
            // Seed even a tap. A released side keeps its last live target
            // while the other hand remains free to aim somewhere else.
            constexpr float maxReach = 768.f * 2.f;  // 200% in the Stream Range slider.
            Crosshair view;
            for (int i = 0; i < 2; ++i) {
                if (!(mask & (1 << i))) continue;
                auto& hit = liveHits[i];
                hit.target = ResolveHit(player,nullptr,maxReach,trace,1 << i,nullptr,&view);
                hit.distance = view.distance;
            }
            bool wake;
            std::size_t depth;
            {
                std::scoped_lock lock(meterGate);
                wake = frames.Push({slice,liveHits});
                depth = frames.pending.size();
            }
            for (int i = 0; i < 2; ++i)
                if (!(mask & (1 << i))) liveHits[i] = {};
            if (trace && (prior != mask || depth == 4))
                SKSE::log::info("[Milk Spray] serial={} hands={}->{} ms={}/{} queued={} captureMs={:.3f}",
                    slice.serial,prior,mask,slice.elapsed[0],slice.elapsed[1],depth,
                    std::chrono::duration<double,std::milli>(Clock::now()-begin).count());
            if (wake) {
                if (auto* source = SKSE::GetModCallbackEventSource()) {
                    SKSE::ModCallbackEvent event{RE::BSFixedString("MMESpray_PlayerFlow"),{},static_cast<float>(mask),player};
                    source->SendEvent(&event);
                }
            }
        }

        void UpdateJets(RE::Actor* player, float now, FrameOrigins* shared = nullptr)
        {
            const auto cast = player && !player->IsDead() ? PlayerCast(player,channels[0]) : CastingHands{};
            trackingPlayer = cast.mask != 0;
            for (int i = 0; i < 2; ++i) {
                const int mask = cast.merged ? (i ? 0 : 3) : (cast.mask & (1 << i));
                auto& jet = jets[i];
                if (jet.nozzles != mask) {
                    jet = {};
                    if (!mask) continue;
                    jet.actor = player->GetHandle();
                    jet.channel = channels[0];
                    jet.start = now;
                    jet.trace = logging->load();
                    jet.nozzles = mask;
                }
                if (mask) jet.Align(player,now,shared);
            }
            CaptureFrame(player,cast.mask);
        }

        int NewProbe(float now, RE::Actor* caster)
        {
            // A caster may unload while its Papyrus callback is waiting.
            if (probes.size() >= 64) std::erase_if(probes,[now](auto& p) { return now - p.second.queuedAt > 5.f; });
            if (probes.size() >= 128) {
                if (!probeAlarm) SKSE::log::error("[Milk Magic] hit queue full for {:08X}",caster->GetFormID());
                probeAlarm = true;
                return 0;
            }
            if (nextProbe >= 2000000000) nextProbe = 0;
            const int ticket = ++nextProbe;
            probes[ticket].queuedAt = now;
            return ticket;
        }

        void PruneTickets(float now, int discardMask = 0)
        {
            std::erase_if(blastTickets,[now,discardMask](int ticket) {
                const auto it = probes.find(ticket);
                if (it == probes.end()) return true;
                if (!(it->second.blastHand & discardMask) && now - it->second.queuedAt < 2.f) return false;
                probes.erase(it);
                return true;
            });
        }

        std::vector<Stream> playerBursts;
        BlastHistory blastHistory;
        struct ReleaseFrame
        {
            Stream snapshot;
            std::array<RE::ActorHandle,2> targets{};
            struct Projectile { RE::ProjectileHandle handle; int hand; };
            std::vector<Projectile> arrivals;
        };
        BlastQueue<ReleaseFrame> releases;

        // Save both rays once. A projectile can take another frame to enter
        // the manager, by which time the player may already have turned.
        void BeginRelease(RE::Actor* player, CastingHands hands, std::uint32_t at)
        {
            if (!player || player->IsDead() || !player->Is3DLoaded()) return;
            auto* frame = releases.Start(at,hands.mask,hands.merged);
            if (!frame) return;
            auto& s = frame->snapshot;
            s.actor = player->GetHandle();
            s.channel = playerLance;
            s.start = Now();
            s.trace = logging->load();
            s.valid = s.Locate(player);
            Crosshair view;
            for (int i = 0; i < 2; ++i)
                frame->targets[i] = ResolveHit(player,nullptr,6400.f,s.trace,1 << i,&s,&view);
            busy = true;
        }

        int PublishRelease(RE::Actor* player, float now, BlastQueue<ReleaseFrame>::Release& release)
        {
            auto& frame = release.capture;
            const auto& s = frame.snapshot;
            std::array<int,2> counts{};
            for (const auto& shot : frame.arrivals) {
                auto& burst = playerBursts.emplace_back(s);
                burst.shot = shot.handle;
                burst.nozzles = release.dual && frame.arrivals.size() == 1 ? 3 : shot.hand;
                const int mask = burst.nozzles & ~release.cancelled;
                if (!mask) { playerBursts.pop_back(); continue; }
                burst.visibleHands = mask;
                // The two hand nodes are offset from the crosshair. Converge once
                // at launch, then leave flight, interception and collision to Skyrim.
                const unsigned side = mask == 2 ? 1 : 0;
                if (auto missile = shot.handle.get(); missile && s.handAimUntil[side] > 0.f) {
                    auto direction = s.handAim[side] - missile->GetPosition();
                    if (direction.Unitize() > 1.f) {
                        auto& data = missile->GetProjectileRuntimeData();
                        if (direction.Dot(data.linearVelocity) > 0.f)
                            data.linearVelocity = direction * data.linearVelocity.Length();
                        if (direction.Dot(data.velocity) > 0.f)
                            data.velocity = direction * data.velocity.Length();
                    }
                }
                if (mask & 1) ++counts[0];
                if (mask & 2) ++counts[1];
                if (s.trace && logging->load())
                    SKSE::log::info("[Milk Blast] player shot={:08X} mask={} delay={:.3f}",burst.shot.native_handle(),mask,now - s.start);
            }
            int available = 0;
            {
                std::scoped_lock lock(aimGate);
                PruneTickets(now);
                while (counts[0] || counts[1]) {
                    int first = 0;
                    for (int i = 0; i < 2; ++i) {
                        if (!counts[i]) continue;
                        --counts[i];
                        const int ticket = NewProbe(now,player);
                        if (!ticket) continue;
                        probes[ticket] = {frame.targets[i],now,true,1 << i,0};
                        if (first) probes[first].partner = ticket;
                        first = ticket;
                        blastTickets.push_back(ticket);
                        available |= 1 << i;
                    }
                }
            }
            frame.arrivals.clear();
            return available;
        }

        void FindReleases(RE::Actor* player, float now)
        {
            if (!player || player->IsDead() || !player->Is3DLoaded()) {
                releases.pending.clear();
                return;
            }
            const auto tick = PlayingTime();
            const auto& sample = releases.pending.front().capture.snapshot;
            for (auto h : Projectiles()) {
                auto shot = h.get();
                if (!sample.Match(shot.get(),player) || blastHistory.Seen(h.native_handle())) continue;
                const auto& data = shot->GetProjectileRuntimeData();
                const int side = Side(data.castingSource);
                if (!side || !(data.livingTime >= 0.f && data.livingTime <= .4f)) continue;
                const auto lifetime = static_cast<unsigned>(data.livingTime * 1000.f);
                if (auto* release = releases.Claim(tick,side,lifetime)) {
                    blastHistory.Accept(h.native_handle());
                    release->capture.arrivals.push_back({h,side});
                }
            }
            int available = 0;
            for (auto& item : releases.pending)
                if (item.matched) available |= PublishRelease(player,now,item);
            releases.Finish(tick);
            if (available) {
                if (auto* source = SKSE::GetModCallbackEventSource()) {
                    SKSE::ModCallbackEvent event{RE::BSFixedString("MMESpray_PlayerBurst"),{},static_cast<float>(available),player};
                    source->SendEvent(&event);
                }
            }
        }

        struct Check { RE::ActorHandle victim; float until; };
        std::vector<Check> checks;

        // Fire-and-forget casts leave IsCasting immediately. Follow the emitters
        // separately so they neither spend Spray time nor repeat the original hit.
        std::unordered_map<RE::FormID,Stream> blasts;

        void TrackBlast(RE::Actor* caster, RE::SpellItem* spell, RE::ProjectileHandle shot = {})
        {
            if (!caster || caster->IsDead() || !caster->Is3DLoaded()) return;
            if (auto old = blasts.find(caster->GetFormID()); old != blasts.end()) {
                if (!shot.native_handle() && old->second.shot.get()) return;
                old->second.HideBlast();
            }
            auto& burst = blasts.insert_or_assign(caster->GetFormID(), Stream{}).first->second;
            burst.actor = caster->GetHandle();
            burst.channel = spell;
            burst.shot = shot;
            burst.start = Now();
            burst.trace = logging->load();
            busy = true;
        }

        // Papyrus saves and returns both hands. Only watch the named combat follower.
        // Borrow the current controller only. Never edit NPC bases, shared styles or inventory.
        struct Guard
        {
            RE::ActorHandle actor;
            bool trace{};
            float next{}, equipAt{};
            unsigned melee{}, bow{}, spells{}, accepted{}, equips{}, styles{};
            RE::CombatController* controller{};  // identity only, never dereference a cached controller
            RE::TESCombatStyle* previous{};
            RE::BGSKeyword* order{};
            float reach{768.f}, nextAim{};
            bool allowLance{true};
            RE::ActorHandle target{};
        };
        std::unordered_map<RE::FormID,Guard> guards;

        // Event callbacks can arrive off the game thread. Keep their counts separate.
        struct Evidence final : RE::BSTEventSink<RE::TESHitEvent>
        {
            struct Counts { unsigned hits{}, casts{}; };
            std::atomic_bool active{};
            std::mutex lock;
            std::unordered_map<RE::FormID,Counts> counts;
            std::unordered_map<RE::FormID,RE::FormID> shields;

            void Record(RE::FormID id, RE::FormID source, bool cast)
            {
                {
                    std::scoped_lock guard(lock);
                    if (!counts.contains(id)) return;
                }
                // The game's form table has its own lock.
                if (cast) {
                    auto* spell = RE::TESForm::LookupByID<RE::SpellItem>(source);
                    if (!spell || spell == npcLance || spell == impactSpell ||
                        spell->GetSpellType() != RE::MagicSystem::SpellType::kSpell) return;
                } else if (!RE::TESForm::LookupByID<RE::TESObjectWEAP>(source)) return;
                std::scoped_lock guard(lock);
                auto found = counts.find(id);
                if (found == counts.end()) return;
                auto& n = cast ? found->second.casts : found->second.hits;
                if (++n == 1) SKSE::log::info("[Silly] actor={:08X} observed={} source={:08X}",id,cast ? "other spell" : "weapon hit",source);
            }

            RE::BSEventNotifyControl ProcessEvent(const RE::TESHitEvent* e, RE::BSTEventSource<RE::TESHitEvent>*) override
            {
                if (active && logging->load() && e && e->cause && e->source)
                    Record(e->cause->GetFormID(),e->source,false);
                return RE::BSEventNotifyControl::kContinue;
            }
        } evidence;

        void ReleaseOrders(const Guard& g)
        {
            if (auto a = g.actor.get()) {
                for (auto* key : {mageTarget,nearOrder,farOrder})
                    if (key && a->GetLinkedRef(key)) a->extraList.SetLinkedRef(nullptr,key);
                if (!g.controller || !mageStyle) return;
                auto* current = a->GetActorRuntimeData().combatController;
                if (current == g.controller && current->combatStyle == mageStyle) {
                    current->combatStyle = g.previous;
                    if (current->inventory) current->inventory->dirty = true;
                }
            }
        }

        void ReleaseGuard(RE::FormID id, const Guard& g)
        {
            ReleaseOrders(g);
            std::scoped_lock guard(evidence.lock);
            evidence.shields.erase(id);
            if (auto it = evidence.counts.find(id); it != evidence.counts.end()) {
                if (logging->load()) SKSE::log::info("[Silly] end actor={:08X} stops melee={} bow={} spell={} weaponHits={} otherCasts={} accepted={} equips={} styles={}",
                    id,g.melee,g.bow,g.spells,it->second.hits,it->second.casts,g.accepted,g.equips,g.styles);
                evidence.counts.erase(it);
                evidence.active = !evidence.counts.empty();
            }
        }

        // MagicCaster states are values. A bit test also matches a ready
        // hand and can keep a stalled caster from getting a fresh order.
        bool Casting(const RE::MagicCaster* hand)
        {
            using Cast = RE::MagicCaster::State;
            return hand && hand->currentSpell && (hand->state == Cast::kCharging || hand->state == Cast::kCasting);
        }

        bool GuardCombat(Guard& g, float now)
        {
            if (now < g.next) return true;
            g.next = now + .05f;
            auto a = g.actor.get();
            if (!a || a->IsDead() || a->IsDisabled() || !a->Is3DLoaded() || !a->IsInCombat()) return false;
            // Select from the combat override list only on a change. Skyrim
            // keeps aiming the current spell without repeated equipment calls.
            const auto target = a->GetActorRuntimeData().currentCombatTarget;
            if (mageTarget && nearOrder && farOrder && (target != g.target ||
                    (now >= g.nextAim && !streams.contains(a->GetFormID())))) {
                g.nextAim = now + .55f;
                const auto foe = target.get();
                RE::BGSKeyword* choice = nullptr;
                if (foe && foe.get()!=a.get() && !foe->IsDead() && !foe->IsChild() && !foe->AsActorState()->IsBleedingOut()) {
                    const float distance = a->GetDistance(foe.get());
                    // Test the stream's actual line, including enemies behind the
                    // caster. A facing-dependent LOS check can prevent the turn.
                    if (distance <= 6400.f && (distance <= g.reach || g.allowLance) && a->IsHostileToActor(foe.get()) &&
                        ResolveHit(a.get(),foe.get(),6400.f,false) == target)
                        choice = distance <= g.reach ? nearOrder : farOrder;
                }
                if (choice != g.order || target != g.target) {
                    if (g.order && choice != g.order) a->extraList.SetLinkedRef(nullptr,g.order);
                    if (target != g.target) a->extraList.SetLinkedRef(foe.get(),mageTarget);
                    if (choice) a->extraList.SetLinkedRef(foe.get(),choice);
                    g.target = target;
                    g.order = choice;
                    a->EvaluatePackage();
                    if (g.trace && logging->load()) SKSE::log::info("[Silly] order actor={:08X} enemy={:08X} spell={}",a->GetFormID(),foe ? foe->GetFormID() : 0,choice == nearOrder ? "spray" : choice ? "lance" : "move");
                }
            }
            // Let the engine select magic up front. The hand guard still covers
            // draws already in progress and spells added by other mods.
            auto* current = a->GetActorRuntimeData().combatController;
            if (mageStyle && current && current->combatStyle && current->combatStyle != mageStyle &&
                current != g.controller) {
                g.controller = current;
                g.previous = current->combatStyle;
                current->combatStyle = mageStyle;
                if (current->inventory) current->inventory->dirty = true;
                ++g.styles;
            }
            const auto* state = a->AsActorState();
            using Attack = RE::ATTACK_STATE_ENUM;
            using Cast = RE::MagicCaster::State;
            const auto attack = state->GetAttackState();
            const bool draw = attack == Attack::kBowDraw || attack == Attack::kBowAttached || attack == Attack::kBowDrawn;
            const bool swing = attack == Attack::kDraw || attack == Attack::kSwing || attack == Attack::kBash;
            auto milk = [](RE::MagicItem* spell) {
                return spell == npcLance || std::ranges::find(channels,spell) != channels.end();
            };
            // Read just the existing hands. A fighter may have no spell casters at all.
            auto& hands = a->GetActorRuntimeData().magicCasters;
            using Slot = RE::Actor::SlotTypes;
            auto* left = hands[Slot::kLeftHand];
            auto* right = hands[Slot::kRightHand];
            // The combat package owns both hands. Only intervene when an
            // actual weapon attack slips through (for example an existing draw).
            const bool equip = (draw || swing) && now >= g.equipAt && a->GetEquippedObject(false) != channels[1];
            if (!equip && !draw && !swing && !Casting(left) && !Casting(right)) return true;
            if (state->IsBleedingOut() || state->IsStaggered() || state->GetKnockState() != RE::KNOCK_STATE_ENUM::kNormal ||
                state->GetSitSleepState() != RE::SIT_SLEEP_STATE::kNormal || a->IsInKillMove() ||
                a->GetCurrentScene() || a->IsOnMount() || a->IsInRagdollState()) return true;

            // Leave both hands alone during a milk cast. Never interrupt voice or instant casts.
            if ((Casting(left) && milk(left->currentSpell)) || (Casting(right) && milk(right->currentSpell))) return true;
            if (draw || swing) {
                if (a->NotifyAnimationGraph(draw ? "bowStop" : "attackStop")) ++g.accepted;
                ++(draw ? g.bow : g.melee);
            }
            for (auto slot : { Slot::kLeftHand, Slot::kRightHand }) {
                auto* hand = hands[slot];
                if (!Casting(hand) || milk(hand->currentSpell)) continue;
                const auto type = hand->currentSpell->GetSpellType();
                using Type = RE::MagicSystem::SpellType;
                if (type == Type::kSpell || type == Type::kStaffEnchantment || type == Type::kScroll) {
                    hand->InterruptCast(hand->state == Cast::kCharging);
                    ++g.spells;
                }
            }
            // A stop event alone can leave an archer aiming.
            if (equip) {
                if (!a->HasSpell(channels[1])) return false;
                if (auto* manager = RE::ActorEquipManager::GetSingleton(); manager && rightHand) {
                    manager->EquipSpell(a.get(),channels[1],rightHand);
                    if (++g.equips == 1 && g.trace && logging->load())
                        SKSE::log::info("[Silly] equip actor={:08X} sprayInHand={}",a->GetFormID(),a->GetEquippedObject(false)==channels[1]);
                }
                g.equipAt = now + .4f;
            }
            g.next = now + .1f;
            return true;
        }

        // Begin at release even if the Papyrus cast event is waiting in the queue.
        struct Release final : RE::BSTEventSink<RE::TESSpellCastEvent>
        {
            RE::BSEventNotifyControl ProcessEvent(const RE::TESSpellCastEvent* e, RE::BSTEventSource<RE::TESSpellCastEvent>*) override
            {
                if (e && e->object) {
                    for (auto* spell : channels) {
                        if (spell && spell->GetFormID() == e->spell) {
                            Track(nullptr,e->object->As<RE::Actor>(),spell,logging->load());
                            return RE::BSEventNotifyControl::kContinue;
                        }
                    }
                    for (auto* spell : { playerLance,npcLance }) {
                        if (!spell || spell->GetFormID() != e->spell) continue;
                        auto* caster = e->object->As<RE::Actor>();
                        if (caster && caster->IsPlayerRef() && spell == playerLance) {
                            // The engine can clear its dual-cast flag before the queued task runs.
                            const auto hands = PlayerCast(caster,spell,true);
                            SKSE::GetTaskInterface()->AddTask([generation=epoch.load(),hands,at=PlayingTime()] {
                                if (generation == epoch) BeginRelease(RE::PlayerCharacter::GetSingleton(),hands,at);
                            });
                            break;
                        }
                        if (caster) SKSE::GetTaskInterface()->AddTask([actor=caster->GetHandle(),spell,generation=epoch.load()] {
                            if (generation == epoch) TrackBlast(actor.get().get(),spell);
                        });
                    }
                    if (evidence.active && logging->load()) evidence.Record(e->object->GetFormID(),e->spell,true);
                }
                return RE::BSEventNotifyControl::kContinue;
            }
        } release;

        struct Driver final : RE::BSTEventSink<RE::InputEvent*>
        {
            RE::BSEventNotifyControl ProcessEvent(RE::InputEvent* const*, RE::BSTEventSource<RE::InputEvent*>*) override
            {
                if ((busy || reacting) && !queued.exchange(true)) {
                    SKSE::GetTaskInterface()->AddTask([generation = epoch.load()] {
                        if (epoch == generation && !RE::UI::GetSingleton()->GameIsPaused()) {
                            const float now = Now();
                            auto* player = RE::PlayerCharacter::GetSingleton();
                            FrameOrigins origins;
                            if (trackingPlayer) UpdateJets(player,now,&origins);
                            if (!releases.pending.empty()) FindReleases(player,now);
                            std::erase_if(playerBursts,[player,now](Stream& s) {
                                if (player && player->Is3DLoaded() && now - s.start < 66.f && s.FlyBlast(player,now)) return false;
                                s.HideBlast();
                                return true;
                            });
                            std::erase_if(streams,[now](auto& item) {
                                auto& s = item.second;
                                auto a = s.actor.get();
                                if (!a || a->IsDead() || !a->IsCasting(s.channel)) return true;
                                s.Align(a.get(),now);
                                return false;
                            });
                            if (reacting) TickReactions(now);
                            std::erase_if(checks,[now](auto& check) {
                                auto target = check.victim.get();
                                if (!target) return true;
                                const bool stagger = target->AsActorState()->IsStaggered() || target->IsStaggering();
                                if (!stagger && now < check.until) return false;
                                SKSE::log::info("[Spray] stagger observed {:08X} {}",target->GetFormID(),stagger);
                                return true;
                            });
                            std::erase_if(guards,[now](auto& item) {
                                if (GuardCombat(item.second,now)) return false;
                                ReleaseGuard(item.first,item.second);
                                return true;
                            });
                            std::erase_if(blasts,[now](auto& item) {
                                auto& s = item.second;
                                auto a = s.actor.get();
                                const auto elapsed = now - s.start;
                                if (a && a->Is3DLoaded() && elapsed < 66.f && s.FlyBlast(a.get(),now)) return false;
                                s.HideBlast();
                                if (s.trace && logging->load())
                                    SKSE::log::info("[Milk Blast] actor={:08X} paired frames={}/{} seconds={:.3f}",
                                        item.first,s.hits,s.frames,elapsed);
                                return true;
                            });
                            busy = trackingPlayer || !releases.pending.empty() || !playerBursts.empty() ||
                                !streams.empty() || !checks.empty() || !guards.empty() || !blasts.empty();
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
        fearSpell = files->LookupForm<RE::SpellItem>(0x843,"MMESprayTest.esp");
        chiefs = files->LookupForm<RE::BGSListForm>(0x84F,"MMESprayTest.esp");
        bosses = files->LookupForm<RE::BGSListForm>(0x844,"MMESprayTest.esp");
        if (!fearSpell || fearSpell->effects.size()!=1 || !fearSpell->effects[0] ||
            !fearSpell->effects[0]->baseEffect || !bosses || bosses->forms.empty()) {
            fearSpell = nullptr;
            SKSE::log::warn("[Spray] Missing fear effect or boss list. Check the Milk Magic installation.");
        }
        if (!impactSpell || impactSpell->effects.empty() || !impactSpell->effects[0]) {
            impactSpell = nullptr;
            SKSE::log::warn("[Spray] missing impact spell. Reinstall the matching overlay.");
        }
        nearOrder = files->LookupForm<RE::BGSKeyword>(0x834,"MMESprayTest.esp");
        farOrder = files->LookupForm<RE::BGSKeyword>(0x835,"MMESprayTest.esp");
        mageTarget = files->LookupForm<RE::BGSKeyword>(0x833,"MMESprayTest.esp");
        mageStyle = files->LookupForm<RE::TESCombatStyle>(0x82C,"MMESprayTest.esp");
        logging = &trace;
        channels = { files->LookupForm<RE::SpellItem>(0x804,"MMESprayTest.esp"),
                     files->LookupForm<RE::SpellItem>(0x821,"MMESprayTest.esp"),
                     files->LookupForm<RE::SpellItem>(0x822,"MMESprayTest.esp"),
                     files->LookupForm<RE::SpellItem>(0x836,"MMESprayTest.esp") };
        npcLance = files->LookupForm<RE::SpellItem>(0x82A,"MMESprayTest.esp");
        playerLance = files->LookupForm<RE::SpellItem>(0x828,"MMESprayTest.esp");
        if (const auto* defaults = RE::BGSDefaultObjectManager::GetSingleton())
            rightHand = defaults->GetObject<RE::BGSEquipSlot>(RE::DEFAULT_OBJECT::kRightHandEquip);
        if (!rightHand) SKSE::log::warn("[Silly] Missing right hand slot. Automatic Milk Spray equip disabled.");
        if (auto* events = RE::ScriptEventSourceHolder::GetSingleton()) {
            events->AddEventSink(&release);
            events->AddEventSink(&evidence);
        }
        if (auto* input = RE::BSInputDeviceManager::GetSingleton()) input->AddEventSink(&driver);
    }

    void Reset()
    {
        ++epoch;
        busy = false;
        jets = {};
        lastJetHit = {};
        liveHits = {};
        flow.active = 0;
        listening = false;
        trackingPlayer = false;
        for (auto& burst : playerBursts) burst.HideBlast();
        for (auto& entry : blasts) entry.second.HideBlast();
        playerBursts.clear();
        blastHistory = {};
        releases.pending.clear();
        streams.clear();
        checks.clear();
        for (auto& entry : guards) ReleaseOrders(entry.second);
        guards.clear();
        blasts.clear();
        std::scoped_lock lock(gate,aimGate,evidence.lock,meterGate);
        meter = {};
        frames.Clear();
        blastTickets.clear();
        evidence.active = false;
        evidence.counts.clear();
        evidence.shields.clear();
        ready.clear();
        fearRolls.clear();
        lastFearAt = -1.f;
        ClearReactions();
        knockRolls.clear();
        lastSlipAt = -1.f;
        lastBlastAt.clear();
        nextBlastPrune = 0.f;
        shots.clear();
        shotAlarm = false;
        probes.clear();
        probeAlarm = false;
    }

    bool Origin(RE::Actor* actor, Point& point)
    {
        if (actor->IsPlayerRef() && trackingPlayer) {
            const auto* left = Jet(1);
            const auto* right = Jet(2);
            if (left && left->valid && right && right->valid) point = (left->points[0]+right->points[1])*.5f;
            else if (left && left->valid) point = left->points[0];
            else if (right && right->valid) point = right->points[1];
            else return false;
            return true;
        }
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
            if (a->IsPlayerRef() && spell && spell == channels[0]) {
                UpdateJets(a.get(),Now());
                if (trackingPlayer) busy = true;
                return;
            }
            if (!spell) {
                if (a->IsPlayerRef() && trackingPlayer) UpdateJets(a.get(),Now());
                streams.erase(id);
                return;
            }
            if (auto it = streams.find(id); it != streams.end() && it->second.channel == spell) return;
            auto& s = streams.insert_or_assign(id,Stream{}).first->second;
            s.actor = actor;
            s.channel = spell;
            s.trace = trace;
            s.start = Now();
            s.Align(a.get(),s.start);
            busy = true;
        });
    }

    bool IsMageShield(RE::Actor* a, RE::TESObjectARMO* armor)
    {
        if (!mageStyle || !armor || !a || !armor->IsShield()) return false;
        std::scoped_lock lock(evidence.lock);
        const auto it = evidence.shields.find(a->GetFormID());
        return it != evidence.shields.end() && it->second == armor->GetFormID();
    }

    static void Watch(RE::Actor* caster, bool enabled, bool trace, RE::FormID shield, float reach = 768.f, bool allowLance = true)
    {
        if (!caster || !logging || caster->IsPlayerRef()) return;
        SKSE::GetTaskInterface()->AddTask([actor=caster->GetHandle(),enabled,trace,shield,reach,allowLance,generation=epoch.load()] {
            if (generation != epoch) return;
            auto a = actor.get();
            if (!a) return;
            const auto id = a->GetFormID();
            if (!enabled) {
                if (auto it = guards.find(id); it != guards.end()) {
                    ReleaseGuard(id,it->second);
                    guards.erase(it);
                }
                return;
            }
            if (!channels[1] || !a->IsInCombat() || a->IsChild() || a->IsDead() || !a->Is3DLoaded()) return;
            auto [it,added] = guards.try_emplace(id,Guard{actor,trace});
            it->second.reach = reach;
            it->second.allowLance = allowLance;
            if (shield) {
                std::scoped_lock lock(evidence.lock);
                evidence.shields[id] = shield;
            }
            busy = true;
            if (trace && logging->load()) {
                std::scoped_lock guard(evidence.lock);
                if (evidence.counts.try_emplace(id).second) SKSE::log::info("[Silly] start actor={:08X}",id);
                evidence.active = true;
            }
            if (added && !GuardCombat(it->second,Now())) {
                ReleaseGuard(id,it->second);
                guards.erase(it);
            }
        });
    }

    // Re-select a stalled UseMagic order without restraining the actor or
    // resetting the follower AI. The next aim check restores a clear shot.
    void RearmMage(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* enemy)
    {
        if (!caster || !enemy) return;
        SKSE::GetTaskInterface()->AddTask([actor=caster->GetHandle(),target=enemy->GetHandle(),generation=epoch.load()] {
            if (generation != epoch) return;
            auto a = actor.get();
            if (!a || !a->IsInCombat() || !a->Is3DLoaded() || a->IsDead()) return;
            const auto id = a->GetFormID();
            auto it = guards.find(id);
            if (it == guards.end() || streams.contains(id)) return;
            auto& g = it->second;
            if (!g.order || g.target != target || a->GetActorRuntimeData().currentCombatTarget != target) return;
            using Slot = RE::Actor::SlotTypes;
            auto& hands = a->GetActorRuntimeData().magicCasters;
            if (Casting(hands[Slot::kLeftHand]) || Casting(hands[Slot::kRightHand])) return;
            a->extraList.SetLinkedRef(nullptr,g.order);
            g.order = nullptr;
            g.nextAim = Now() + .45f;
            a->EvaluatePackage(true,false);
            if (g.trace && logging->load()) SKSE::log::info("[Silly] retry order actor={:08X}",id);
        });
    }

    void WatchCombat(RE::StaticFunctionTag*, RE::Actor* caster, bool enabled, bool trace)
    {
        Watch(caster,enabled,trace,0);
    }

    void BeginMage(RE::StaticFunctionTag*, RE::Actor* caster, RE::TESObjectARMO* ordinaryShield, bool trace, float reach)
    {
        BeginMageOrders(nullptr,caster,ordinaryShield,trace,reach,true);
    }

    void BeginMageOrders(RE::StaticFunctionTag*, RE::Actor* caster, RE::TESObjectARMO* ordinaryShield, bool trace, float reach, bool allowLance)
    {
        Watch(caster,true,trace,ordinaryShield && ordinaryShield->IsShield() &&
            ordinaryShield->GetSlotMask().underlying() == static_cast<std::uint32_t>(RE::BIPED_MODEL::BipedObjectSlot::kShield) ? ordinaryShield->GetFormID() : 0, reach, allowLance);
    }


    static bool Attack(RE::Actor* a, RE::Actor* b, bool lance, bool trace)
    {
        if (!a || !b || a->IsDead() || b->IsDead() || a->IsChild() || b->IsChild() ||
            a->AsActorState()->IsBleedingOut() || b->AsActorState()->IsBleedingOut() || !a->IsHostileToActor(b)) return false;
        // Confirm the first obstacle and launch on the same frame.
        if (ResolveHit(a,b,6400.f,trace).get().get() != b) return false;
        if (!lance) return true;
        Point start;
        if (!Origin(a,start)) return false;
        auto* aim = Find(b->Get3D(false),"NPC Spine2 [Spn2]");
        auto end = b->GetPosition();
        end.z += b->GetHeight()*.55f;
        if (aim) end = aim->world.translate;
        const auto diff = end - start;
        const float range = diff.Length();
        if (!(range > 0.f && range <= 6400.f)) return false;
        auto* files = RE::TESDataHandler::GetSingleton();
        if (!files) return false;
        auto* spell = npcLance;
        auto* projectile = files->LookupForm<RE::BGSProjectile>(0x82B,"MMESprayTest.esp");
        if (!spell || !projectile) return false;
        const RE::Projectile::ProjectileRot angles{ -std::atan2(diff.z,std::hypot(diff.x,diff.y)), std::atan2(diff.x,diff.y) };
        RE::Projectile::LaunchData data(projectile,a,start,angles);
        data.spell = spell;
        data.castingSource = Source::kLeftHand;
        data.useOrigin = true;
        data.autoAim = false;
        RE::ProjectileHandle shot{};
        RE::Projectile::Launch(&shot,data);
        if (!shot.native_handle()) return false;
        TrackBlast(a,spell,shot);
        if (auto burst = blasts.find(a->GetFormID()); burst != blasts.end()) {
            burst->second.aim = end;
            burst->second.aimUntil = burst->second.start + 1.f;
        }
        if (trace && logging && logging->load())
            SKSE::log::info("[Milk Blast] {:08X} -> {:08X} range={:.1f} shot={:08X}",a->GetFormID(),b->GetFormID(),range,shot.native_handle());
        return true;
    }

    void Lance(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* target, bool trace)
    {
        if (!caster || !target || caster == target || caster->IsPlayerRef()) return;
        SKSE::GetTaskInterface()->AddTask([source=caster->GetHandle(), victim=target->GetHandle(), trace, generation=epoch.load()] {
            if (generation == epoch) Attack(source.get().get(),victim.get().get(),true,trace);
        });
    }

    // A queued attack can still fail. Give Papyrus a receipt before spending milk.
    int Aim(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* target, bool lance, bool trace)
    {
        auto* tasks = SKSE::GetTaskInterface();
        if (!tasks || !caster || !target || caster == target || caster->IsPlayerRef()) return 0;
        int ticket;
        {
            std::scoped_lock lock(aimGate);
            if (shots.size() >= 128) {
                if (!shotAlarm) SKSE::log::error("[Milk Magic] attack queue full for {:08X}",caster->GetFormID());
                shotAlarm = true;
                return 0;
            }
            if (nextShot >= 2000000000) nextShot = 0;
            ticket = ++nextShot;
            shots.emplace(ticket,0);
        }
        tasks->AddTask([source=caster->GetHandle(), victim=target->GetHandle(), ticket, lance, trace] {
            std::scoped_lock lock(aimGate);
            auto it = shots.find(ticket);
            if (it == shots.end()) return; // cancelled or game reloaded
            it->second = Attack(source.get().get(),victim.get().get(),lance,trace) ? 1 : -1;
        });
        return ticket;
    }

    int Result(RE::StaticFunctionTag*, int ticket, bool cancel)
    {
        std::scoped_lock lock(aimGate);
        auto it = shots.find(ticket);
        if (it == shots.end()) return -1;
        const int result = it->second;
        if (result || cancel) shots.erase(it);
        return result;
    }

    // Keep the first physical obstruction, including scenery without a reference.
    static Contact Pick(RE::bhkWorld* world, RE::Actor* caster, RE::CFilter filter, Point from, Point to)
    {
        const auto scale = RE::bhkWorld::GetWorldScale();
        for (int i = 0; i < 6; ++i) {
            RE::bhkPickData pick{};
            pick.rayInput.from = RE::hkVector4(from * scale);
            pick.rayInput.to = RE::hkVector4(to * scale);
            pick.rayInput.filterInfo = filter;
            world->PickObject(pick);
            auto& hit = pick.rayOutput;
            if (!hit.HasHit()) return { to };
            const auto point = from + (to - from) * hit.hitFraction;
            auto* ref = RE::TESHavokUtilities::FindCollidableRef(*hit.rootCollidable);
            if (ref != caster) {
                return { point, ref ? ref->As<RE::Actor>() : nullptr, ref ? ref->GetFormID() : 0u,
                         static_cast<int>(hit.rootCollidable->GetCollisionLayer()) };
            }
            // Some outfits use a different collision group from their wearer.
            auto direction = to - point;
            if (direction.Unitize() < 1.f) break;
            from = point + direction;
        }
        return { from };
    }

    static RE::ActorHandle ResolveHit(RE::Actor* caster, RE::Actor* intended, float reach, bool trace, int hand, Stream* burst, Crosshair* shared)
    {
        if (!caster || !caster->Is3DLoaded() || caster->IsDead() || caster->IsChild() ||
            (intended && (!intended->Is3DLoaded() || intended->IsDead() || intended->IsChild()))) return {};
        auto* cell = caster->GetParentCell();
        auto* world = cell ? cell->GetbhkWorld() : nullptr;
        if (!world) return {};
        auto* jet = burst ? burst : Jet(hand);
        const unsigned index = hand == 2 ? 1u : 0u;
        Point origin;
        if (jet && jet->valid) origin = jet->points[index];
        else if (hand) {
            auto* node = Find(caster->Get3D(false),index ? "BreastMagic R" : "BreastMagic L");
            if (!node) return {};
            origin = node->world.translate;
        } else if (!Origin(caster,origin)) {
            origin = caster->GetPosition();
            origin.z += caster->GetHeight() * .68f;
        }
        RE::CFilter own{}, filter{};
        caster->GetCollisionFilterInfo(own);
        filter.SetSystemGroup(own.GetSystemGroup());
        filter.SetCollisionLayer(RE::COL_LAYER::kProjectile);
        Point aim;
        Contact view{};
        if (intended) {
            auto* spine = Find(intended->Get3D(false),"NPC Spine2 [Spn2]");
            aim = spine ? spine->world.translate : intended->GetPosition() + Point(0,0,intended->GetHeight() * .55f);
        } else {
            auto* camera = RE::PlayerCamera::GetSingleton();
            if (!camera || !camera->cameraRoot) return {};
            const auto& transform = camera->cameraRoot->world;
            auto forward = transform.rotate.GetVectorY();
            if (!(forward.Unitize() > .5f)) return {};
            auto start = transform.translate;
            const auto travel = reach + start.GetDistance(hand ? caster->GetPosition() : origin);
            // Share only the camera pick. Each breast has its own path past walls.
            if (shared && shared->ready) view = shared->contact;
            else {
                view = Pick(world,caster,filter,start,start + forward * travel);
                if (shared) {
                    shared->contact = view;
                    shared->ready = true;
                }
            }
            aim = view.point;
            // Stop at the wall even when the over-the-shoulder camera can see around it.
            if ((aim - origin).Dot(forward) <= 0.f) return {};
        }
        auto direction = aim - origin;
        const float distance = direction.Unitize();
        if (!(distance > .01f)) return {};
        // Extend a camera hit slightly inside its surface to avoid a grazing miss.
        const float length = (std::min)(reach,distance + (view.actor ? 3.f : 0.f));
        const auto contact = Pick(world,caster,filter,origin,origin + direction * length);
        if (shared) shared->distance = origin.GetDistance(contact.point);
        auto* actor = contact.actor;
        if (actor && ((intended && actor != intended) || actor == caster || actor->IsDead() ||
                      actor->IsChild() || !actor->Is3DLoaded() || actor->IsDisabled())) actor = nullptr;
        const auto id = actor ? actor->GetFormID() : 0u;
        // Later target searches must not steer a burst already in progress.
        if (!hand && reach == 6400.f) {
            if (auto npc = blasts.find(caster->GetFormID()); npc != blasts.end() && !npc->second.aimUntil) {
                npc->second.aim = contact.point;
                npc->second.aimUntil = npc->second.start + 1.f;
            }
        }
        const auto it = streams.find(caster->GetFormID());
        if (jet || (!hand && it != streams.end())) {
            auto& stream = jet ? *jet : it->second;
            const auto now = Now();
            if (jet) {
                stream.handAim[index] = contact.point;
                stream.handAimUntil[index] = burst ? burst->start + 1.f : now + .45f;
            } else {
                stream.aim = contact.point;
                stream.aimUntil = now + .45f;
            }
            trace = trace && (burst || now >= stream.nextTrace || stream.lastHit != id);
            if (trace) {
                stream.nextTrace = now + 1.f;
                stream.lastHit = id;
            }
        }
        if (trace && logging && logging->load()) {
            SKSE::log::info("[Milk Magic] ray caster={:08X} aim={:08X} camera={:08X}/{} first={:08X}/{} hit={:08X} distance={:.1f} hand={}",
                caster->GetFormID(), intended ? intended->GetFormID() : 0u, view.reference, view.layer,
                contact.reference, contact.layer, id, origin.GetDistance(contact.point),hand);
        }
        return actor ? actor->GetHandle() : RE::ActorHandle{};
    }

    static int QueueProbe(RE::Actor* caster, RE::Actor* intended, float reach, bool trace, int hand)
    {
        auto* tasks = SKSE::GetTaskInterface();
        if (!tasks || !caster || (!intended && !caster->IsPlayerRef()) || caster == intended ||
            !(reach > 0.f && reach <= 6400.f)) return 0;
        const auto now = Now();
        int ticket;
        {
            std::scoped_lock lock(aimGate);
            ticket = NewProbe(now,caster);
            if (!ticket) return 0;
        }
        tasks->AddTask([source=caster->GetHandle(), aim=intended ? intended->GetHandle() : RE::ActorHandle{},
                        directed=intended != nullptr, ticket, reach, trace, hand, generation=epoch.load()] {
            if (generation != epoch) return;
            const auto a = source.get(), b = aim.get();
            auto result = directed && !b ? RE::ActorHandle{} : ResolveHit(a.get(),b.get(),reach,trace,hand);
            if (hand) {
                // After release only the last target can receive its paid fraction.
                auto& previous = lastJetHit[hand - 1];
                if (!Jet(hand) && result != previous) result = {};
                previous = result;
            }
            std::scoped_lock lock(aimGate);
            if (auto it = probes.find(ticket); it != probes.end()) {
                it->second.target = result;
                it->second.done = true;
            }
        });
        return ticket;
    }

    int Probe(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* intended, float reach, bool trace)
    {
        return QueueProbe(caster,intended,reach,trace,0);
    }

    int ProbeHand(RE::StaticFunctionTag*, int hand, float reach, bool trace)
    {
        if (hand != 1 && hand != 2) return 0;
        return QueueProbe(RE::PlayerCharacter::GetSingleton(),nullptr,reach,trace,hand);
    }

    int NextBlast(RE::StaticFunctionTag*)
    {
        const auto now = Now();
        std::scoped_lock lock(aimGate);
        PruneTickets(now);
        if (blastTickets.empty()) return 0;
        const int ticket = blastTickets.front();
        blastTickets.pop_front();
        return ticket;
    }

    int BlastHand(RE::StaticFunctionTag*, int ticket)
    {
        std::scoped_lock lock(aimGate);
        auto it = probes.find(ticket);
        return it == probes.end() ? 0 : it->second.blastHand;
    }

    int BlastPartner(RE::StaticFunctionTag*, int ticket)
    {
        std::scoped_lock lock(aimGate);
        const auto it = probes.find(ticket);
        if (it == probes.end()) return 0;
        const int partner = it->second.partner;
        return partner && std::erase(blastTickets,partner) ? partner : 0;
    }

    bool HitReady(RE::StaticFunctionTag*, int ticket)
    {
        std::scoped_lock lock(aimGate);
        const auto it = probes.find(ticket);
        return it == probes.end() || it->second.done;
    }

    RE::Actor* TakeHit(RE::StaticFunctionTag*, int ticket)
    {
        RE::ActorHandle result{};
        {
            std::scoped_lock lock(aimGate);
            auto it = probes.find(ticket);
            if (it == probes.end()) return nullptr;
            result = it->second.target;
            probes.erase(it);
        }
        return result.get().get();
    }

    float TakeSeconds(RE::StaticFunctionTag*)
    {
        std::scoped_lock lock(meterGate);
        const auto due = meter.Take(PlayingTime());
        return due[0]+due[1];
    }

    std::vector<float> TakeHands(RE::StaticFunctionTag*)
    {
        std::scoped_lock lock(meterGate);
        const auto due = meter.Take(PlayingTime());
        return {due[0],due[1]};
    }

    void ListenFrames(RE::StaticFunctionTag*, bool enable)
    {
        SKSE::GetTaskInterface()->AddTask([generation=epoch.load(),enable] {
            if (generation != epoch || listening == enable) return;
            listening = enable;
            flow.active = 0;
            liveHits = {};
            {
                std::scoped_lock lock(meterGate);
                meter = {};
                frames.Clear();
            }
            if (enable) {
                auto* player = RE::PlayerCharacter::GetSingleton();
                if (player && PlayerCast(player,channels[0]).mask) {
                    UpdateJets(player,Now());
                    if (trackingPlayer) busy = true;
                }
            }
        });
    }

    std::vector<int> NextFrame(RE::StaticFunctionTag*)
    {
        std::array<int,7> snapshot{};
        {
            std::scoped_lock lock(meterGate);
            snapshot = frames.Next(PlayingTime());
        }
        if (snapshot[6] >= static_cast<int>(Frames::expiry)) CancelFrame(nullptr,snapshot[0]);
        return {snapshot.begin(),snapshot.end()};
    }

    RE::Actor* TakeFrameHit(RE::StaticFunctionTag*, int ticket, float reach)
    {
        if (ticket <= 0) return nullptr;
        RE::ActorHandle handle;
        const auto now = PlayingTime();
        {
            std::scoped_lock lock(meterGate);
            handle = frames.Take(ticket,reach,now);
        }
        auto target = handle.get();
        if (!target || target->IsDisabled() || target->IsDead() || target->IsChild() || !target->Is3DLoaded())
            return nullptr;
        return target.get();
    }

    std::uint32_t PlayerMilkHands(RE::Actor* actor)
    {
        if (!actor || !actor->IsPlayerRef()) return 0;
        const auto milk = [](const RE::TESForm* item) {
            return item && (item == channels[0] || item == playerLance);
        };
        return (milk(actor->GetEquippedObject(true)) ? 1u : 0u) |
               (milk(actor->GetEquippedObject(false)) ? 2u : 0u);
    }

    bool MilkCastingReady(RE::StaticFunctionTag*, RE::Actor* actor)
    {
        // Draw and sheathe clips also own the hands, even between casts.
        return PlayerMilkHands(actor) != 0 &&
               actor->AsActorState()->GetWeaponState() != RE::WEAPON_STATE::kSheathed;
    }

    int Hands(RE::StaticFunctionTag*, RE::Actor* actor, RE::SpellItem* spell)
    {
        if (!actor || !spell) return 0;
        if (actor->IsPlayerRef() && spell == channels[0]) return PlayerCast(actor,spell).mask;
        int mask = 0;
        for (auto source : { Source::kLeftHand, Source::kRightHand }) {
            auto* hand = actor->GetMagicCaster(source);
            if (hand && hand->currentSpell == spell && hand->state == RE::MagicCaster::State::kCasting)
                mask |= source == Source::kLeftHand ? 1 : 2;
        }
        return mask;
    }

    static void Interrupt(RE::Actor* actor, RE::SpellItem* spell, int mask)
    {
        for (auto source : { Source::kLeftHand, Source::kRightHand }) {
            if (!(Side(source) & mask)) continue;
            auto* hand = actor->GetMagicCaster(source);
            if (hand && hand->currentSpell == spell &&
                (Casting(hand) || hand->state == RE::MagicCaster::State::kReady))
                hand->InterruptCast(hand->state == RE::MagicCaster::State::kCharging);
        }
    }

    void CancelFrame(RE::StaticFunctionTag*, int serial)
    {
        if (serial <= 0) return;
        const auto generation = epoch.load();
        {
            std::scoped_lock lock(meterGate);
            frames.Cancel(serial);
        }
        SKSE::GetTaskInterface()->AddTask([generation,serial] {
            if (generation != epoch || !listening || !flow.active || flow.serial != serial) return;
            if (auto* player = RE::PlayerCharacter::GetSingleton())
                Interrupt(player,channels[0],flow.active);
        });
    }

    void StopHand(RE::StaticFunctionTag*, RE::SpellItem* spell, int mask)
    {
        if (!spell || (spell != channels[0] && spell != playerLance) || mask < 1 || mask > 3) return;
        SKSE::GetTaskInterface()->AddTask([generation=epoch.load(),spell,mask] {
            if (generation != epoch) return;
            auto* actor = RE::PlayerCharacter::GetSingleton();
            if (!actor || (mask != 3 && PlayerCast(actor,spell,true).merged)) return;
            Interrupt(actor,spell,mask);
            if (spell == channels[0]) {
                if (mask & 1) lastJetHit[0].reset();
                if (mask & 2) lastJetHit[1].reset();
                std::scoped_lock lock(meterGate);
                meter.Discard(mask);
                if (mask == 3 && listening) {
                    frames.Clear();
                    frames.rejected = flow.serial;
                }
            } else {
                for (auto& item : releases.pending) item.cancelled |= mask;
                const auto now = Now();
                std::scoped_lock lock(aimGate);
                PruneTickets(now,mask);
            }
        });
    }

    // A generic Bandit Chief may occupy a boss marker. A named or dungeon
    // boss is still protected even when it inherits a chief's combat template.
    static bool Boss(RE::Actor* actor)
    {
        auto* level = actor->extraList.GetByType<RE::ExtraLeveledCreature>();
        const auto* marker = actor->extraList.GetByType<RE::ExtraLocationRefType>();
        bool marked = marker && marker->locRefType && marker->locRefType->GetFormID() == 0x130F7;
        bool chief = false;
        for (auto* base : std::initializer_list<RE::TESActorBase*>{actor->GetActorBase(), level ? level->originalBase : nullptr, level ? level->templateBase : nullptr}) {
            if (!base) continue;
            if (base->IsUnique() || bosses->HasForm(base)) return true;
            if (marked && chiefs && chiefs->HasForm(base)) chief = true;
        }
        return marked && !chief;
    }

    // Keep normal damage and healing. Only suppress the physical reaction.
    static bool Massive(RE::Actor* target)
    {
        auto* race = target->GetRace();
        return !race || race->data.raceSize > RE::RACE_SIZE::kMedium ||
            target->GetScale() > 1.25f || target->HasKeywordString("ActorTypeDragon") ||
            target->HasKeywordString("ActorTypeGiant") || target->HasKeywordString("ActorTypeMammoth");
    }

    // Empty means eligible. Return the first reason for opt-in diagnostics.
    static const char* ReactionBlock(RE::Actor* caster, RE::Actor* target)
    {
        if (!caster || !target || caster->IsDead() || !target->Is3DLoaded() || target->IsPlayerRef() ||
            target->IsChild() || target->IsDead() || target->IsProtected() || target->IsEssential() ||
            target->IsPlayerTeammate() || target->IsGhost() || target->IsSummoned() || target->IsCommandedActor() ||
            target->IsInKillMove() || target->GetCurrentScene()) return "protected or unavailable";
        if (!target->IsHostileToActor(caster)) return "non-hostile";
        auto* state = target->AsActorState();
        auto* base = target->GetActorBase();
        auto* race = target->GetRace();
        if (!state || state->GetLifeState() != RE::ACTOR_LIFE_STATE::kAlive || state->IsUnconscious()) return "incapacitated";
        if (!base || base->IsInvulnerable() || base->IsProtected() || !race || !race->GetPlayable() ||
            race->data.raceSize != RE::RACE_SIZE::kMedium || !race->HasKeywordString("ActorTypeNPC") ||
            target->GetScale() > 1.25f) return "race, size or protected base";
        if (Boss(target)) return "boss or unique";
        for (const char* keyword : {"ActorTypeUndead","ActorTypeDaedra","ActorTypeDwarven","ActorTypeCreature",
            "ActorTypeGiant","ActorTypeDragon","ActorTypeGhost","Vampire","ImmuneFear","ImmuneToFear","ActorTypeBoss"})
            if (target->HasKeywordString(keyword)) return keyword;
        auto* combat = target->GetActorRuntimeData().combatController;
        return combat && combat->state && combat->IsFleeing() ? "already fleeing" : nullptr;
    }

    static bool ApplyFear(RE::Actor* caster, RE::Actor* target)
    {
        auto* magic = target->AsMagicTarget();
        auto* effect = fearSpell->effects[0];
        if (!magic || magic->HasMagicEffect(effect->baseEffect)) return false;
        auto* fear = RE::TESForm::LookupByID<RE::BGSKeyword>(0x424E0);  // MagicInfluenceFear
        if (fear && target->HasMagicEffectWithKeyword(fear)) return false;
        RE::MagicTarget::AddTargetData hit{};
        hit.caster = caster;
        hit.magicItem = fearSpell;
        hit.effect = effect;
        hit.magnitude = effect->effectItem.magnitude;
        hit.power = 1.f;
        hit.castingSource = Source::kInstant;
        hit.explosionPoint = caster->GetPosition();
        return magic->AddTarget(hit) && magic->HasMagicEffect(effect->baseEffect);
    }

    int Fear(RE::StaticFunctionTag* tag, RE::Actor* caster, RE::Actor* target, int serial, int chance, bool trace)
    {
        return FearTimed(tag,caster,target,serial,chance,trace,300);
    }

    // Record misses and cooldown skips so a held spell cannot roll again.
    // Only a winning roll needs a game-thread task. Confirmation is consumed once.
    int FearTimed(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* target, int serial, int chance, bool trace, int cooldown)
    {
        if (!caster || !target || caster == target || serial <= 0 || chance < 0 || chance > 100 ||
            cooldown < 0 || cooldown > 600 || cooldown%10 || !fearSpell) return 0;
        const auto source = caster->GetHandle(), victim = target->GetHandle();
        const auto id = source.native_handle();
        if (!source || !victim) return 0;
        trace = trace && logging && logging->load();
        const auto generation = epoch.load();
        {
            std::scoped_lock lock(gate);
            auto& roll = fearRolls[id];
            if (roll.serial > serial || generation != epoch) return 0;
            if (roll.serial == serial) {
                if (roll.victim != victim) return 0;
                return roll.result == 1 ? std::exchange(roll.result,0) : roll.result;
            }
            roll = {serial,victim,0};
            // Only new rolls wait. Casts already accepted can still scare different enemies.
            if (cooldown && lastFearAt >= 0.f) {
                const float elapsed = Now() - lastFearAt;
                if (elapsed >= 0.f && elapsed < cooldown) {
                    if (trace) SKSE::log::info("[Spray] fear cooling caster={:08X} target={:08X} cast={} remaining={:.2f}s",
                        caster->GetFormID(),target->GetFormID(),serial,cooldown-elapsed);
                    return 0;
                }
            }
            static std::mt19937 rng(std::random_device{}());
            if (!chance || (chance < 100 && std::uniform_int_distribution<int>(1,100)(rng) > chance)) {
                if (trace) SKSE::log::info("[Spray] fear miss caster={:08X} cast={} chance={}",caster->GetFormID(),serial,chance);
                return 0;
            }
            roll.result = -1;
        }
        SKSE::GetTaskInterface()->AddTask([source,victim,serial,generation,trace,cooldown] {
            const auto key = source.native_handle();
            {
                std::scoped_lock lock(gate);
                auto found = fearRolls.find(key);
                if (generation != epoch || found == fearRolls.end() || found->second.serial != serial) return;
            }
            const auto a = source.get(), b = victim.get();
            const auto* block = ReactionBlock(a.get(),b.get());
            const bool eligible = !block;
            const bool applied = eligible && ApplyFear(a.get(),b.get());
            {
                std::scoped_lock lock(gate);
                if (generation != epoch) return;
                // Remember success time so changing the wait also affects the next cast.
                if (applied) lastFearAt = Now();
                auto found = fearRolls.find(key);
                if (found != fearRolls.end() && found->second.serial == serial)
                    found->second.result = applied ? 1 : 0;
            }
            if (trace) SKSE::log::info("[Spray] fear caster={:08X} target={:08X} cast={} eligible={} applied={} cooldown={}s block={}",
                a ? a->GetFormID() : 0,b ? b->GetFormID() : 0,serial,eligible,applied,cooldown,block ? block : "none");
        });
        return -1;
    }

    namespace
    {
        // A player can release another spell before the previous push lands.
        // Use a ticket per hit instead of replacing the caster's pending result.
        struct PlayerReaction : KnockRoll
        {
            float queuedAt{};
            int fearDelay{}, knockDelay{};
            bool fear{}, knock{}, trace{};
        };
        constexpr std::size_t maxReactions = 16;
        std::vector<PlayerReaction> reactions;

        void ClearReactions()
        {
            reactions.clear();
            reacting = false;
        }

        bool CanPush(RE::Actor* target)
        {
            return !target->IsOnMount() && !target->IsInRagdollState() &&
                target->AsActorState()->GetKnockState() == RE::KNOCK_STATE_ENUM::kNormal &&
                target->AsActorState()->GetSitSleepState() == RE::SIT_SLEEP_STATE::kNormal;
        }

        bool Fell(RE::Actor* target)
        {
            using State = RE::KNOCK_STATE_ENUM;
            const auto state = target->AsActorState()->GetKnockState();
            return state == State::kOut || state == State::kOutLeadIn || state == State::kExplode ||
                state == State::kExplodeLeadIn || state == State::kDown || target->IsInRagdollState();
        }

        // Hold the victim across casters until a push is visible or expires.
        bool PushAvailable(const KnockRoll& roll, float now, int cooldown)
        {
            if (KnockWait(roll.kind,roll.victim.native_handle(),now,cooldown) > 0.f) return false;
            const auto reserved = [&](const KnockRoll& pending) {
                return (pending.stage == KnockStage::Ready || pending.stage == KnockStage::Pushed) &&
                    pending.expires > now && (pending.victim == roll.victim ||
                    (roll.kind == 8 && cooldown && pending.kind == 8));
            };
            for (const auto& entry : knockRolls) if (reserved(entry.second)) return false;
            return !std::ranges::any_of(reactions,reserved);
        }

        void ConfirmKnock(const KnockRoll& roll, float now)
        {
            if (roll.kind == 8) {
                lastSlipAt = now;
                return;
            }
            if (now >= nextBlastPrune) {
                std::erase_if(lastBlastAt,[now](const auto& item) { return now - item.second >= maxBlastCooldown; });
                nextBlastPrune = now + maxBlastCooldown;
            }
            lastBlastAt[roll.victim.native_handle()] = now;
        }

        bool FearReady(float now, int cooldown)
        {
            return !cooldown || lastFearAt < 0.f || now < lastFearAt || now - lastFearAt >= cooldown;
        }

        bool TryPlayerFear(const PlayerReaction& r, RE::Actor* player, RE::Actor* target, float now)
        {
            if (!r.fear) return false;
            {
                std::scoped_lock lock(gate);
                if (!FearReady(now,r.fearDelay)) return false;
            }
            if (!ApplyFear(player,target)) return false;
            std::scoped_lock lock(gate);
            lastFearAt = now;
            return true;
        }

        // Spray tries fear before a slip. Blast tries pressure first and can
        // still cause fear if the push was blocked or never produced a fall.
        int ResolveReaction(const PlayerReaction& r, RE::Actor* target, float now)
        {
            if (!target || target->IsDead() || !target->Is3DLoaded()) return 0;
            if (r.stage == KnockStage::Pushed && now < r.expires && Fell(target)) {
                std::scoped_lock lock(gate);
                ConfirmKnock(r,now);
                return r.kind;
            }
            if (r.stage != KnockStage::Checking && now < r.expires) return -1;
            auto* player = RE::PlayerCharacter::GetSingleton();
            if (ReactionBlock(player,target)) return 0;
            if (r.stage == KnockStage::Checking) {
                if (r.kind != 9 && TryPlayerFear(r,player,target,now)) return 7;
                if (r.knock && CanPush(target)) {
                    std::scoped_lock lock(gate);
                    if (PushAvailable(r,now,r.knockDelay)) return 2;
                }
            }
            return r.kind == 9 && TryPlayerFear(r,player,target,now) ? 7 : 0;
        }

        void TickReactions(float now)
        {
            // Neither engine effects nor event delivery may run under gate.
            std::array<PlayerReaction,maxReactions> snapshot;
            std::size_t count{};
            {
                std::scoped_lock lock(gate);
                for (const auto& r : reactions)
                    if (r.stage != KnockStage::Ready || now >= r.expires) snapshot[count++] = r;
            }
            for (std::size_t i = 0; i < count; ++i) {
                const auto& r = snapshot[i];
                const auto target = r.victim.get();
                const int result = ResolveReaction(r,target.get(),now);
                if (result < 0) continue;
                {
                    std::scoped_lock lock(gate);
                    const auto it = std::ranges::find(reactions,r.serial,&KnockRoll::serial);
                    if (it == reactions.end() || it->stage != r.stage) continue;
                    if (result == 2) {
                        it->stage = KnockStage::Ready;
                        it->expires = now + .8f;
                    } else {
                        reactions.erase(it);
                        reacting = !reactions.empty();
                    }
                }
                if (r.trace && logging->load()) SKSE::log::info("[Spray] reaction ticket={} target={:08X} kind={} result={} ms={:.1f}",
                    r.serial,target ? target->GetFormID() : 0,r.kind,result,(now-r.queuedAt)*1000.f);
                if (auto* source = SKSE::GetModCallbackEventSource()) {
                    SKSE::ModCallbackEvent event{RE::BSFixedString("MMESpray_Reaction"),
                        RE::BSFixedString(std::to_string(result).c_str()),static_cast<float>(r.serial),target.get()};
                    source->SendEvent(&event);
                }
            }
        }
    }

    bool StartReaction(RE::StaticFunctionTag*, RE::Actor* target, int kind, std::vector<int> settings, bool trace, int ticket)
    {
        // The callback transports its ticket as an exactly representable float.
        if (!target || target->IsPlayerRef() || ticket <= 0 || ticket >= (1<<24) || kind < 7 || kind > 9 ||
            settings.size() < 70 || !bosses || bosses->forms.empty() || !SKSE::GetModCallbackEventSource()) return false;
        const auto generation = epoch.load();
        const auto victim = target->GetHandle();
        if (!victim) return false;
        const int fearDelay = settings[61], knockDelay = settings[kind == 8 ? 68 : 69];
        std::scoped_lock lock(gate);
        if (generation != epoch || reactions.size() >= maxReactions ||
            std::ranges::find(reactions,ticket,&KnockRoll::serial) != reactions.end()) return false;
        const auto roll = [](int chance) {
            static std::mt19937 rng(std::random_device{}());
            return chance == 100 || (chance > 0 && chance < 100 && std::uniform_int_distribution<int>(1,100)(rng) <= chance);
        };
        const float now = Now();
        const bool fear = fearSpell && fearDelay >= 0 && fearDelay <= 600 && !(fearDelay%10) &&
            FearReady(now,fearDelay) && roll(settings[59]);
        const bool knock = kind != 7 && knockDelay >= 0 && KnockWait(kind,victim.native_handle(),now,knockDelay) <= 0.f &&
            ((kind == 8 && knockDelay <= 600 && !(knockDelay%10) && roll(settings[67])) ||
             (kind == 9 && settings[64] && settings[66] >= 25 && settings[66] <= 300 &&
              knockDelay <= maxBlastCooldown && !(knockDelay%5)));
        if (!fear && !knock) return false;
        reactions.push_back({{ticket,kind,victim,KnockStage::Checking,0.f},now,fearDelay,knockDelay,
            fear,knock,trace && logging && logging->load()});
        reacting = true;
        return true;
    }

    bool ClaimPush(RE::StaticFunctionTag*, RE::Actor* target, int ticket)
    {
        if (!target) return false;
        const auto victim = target->GetHandle();
        auto* player = RE::PlayerCharacter::GetSingleton();
        const bool valid = player && !player->IsDead() && !target->IsDead() &&
            target->Is3DLoaded() && target->IsHostileToActor(player) && CanPush(target);
        std::scoped_lock lock(gate);
        const auto it = std::ranges::find(reactions,ticket,&KnockRoll::serial);
        if (it == reactions.end() || it->victim != victim || it->stage != KnockStage::Ready) return false;
        const auto now = Now();
        if (now >= it->expires) return false;
        if (!valid) {
            it->expires = now;
            return false;
        }
        it->stage = KnockStage::Pushed;
        it->expires = now + .8f;
        return true;
    }

    // A single cast can ask once, push once and consume its confirmation once.
    // The game's PushActorAway runs in Papyrus. Only the winning roll needs a
    // main-thread eligibility check, and only an observed fall spends the timer.
    int Knock(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* target, int serial,
              int kind, int chance, int cooldown, int strength, bool trace)
    {
        const bool slip = kind == 8;
        if (!caster || !target || caster == target || serial <= 0 || !bosses || bosses->forms.empty() ||
            (slip ? (chance < 0 || chance > 100 || cooldown < 0 || cooldown > 600 || cooldown%10) :
                    (kind != 9 || strength < 25 || strength > 300 ||
                     cooldown < 0 || cooldown > maxBlastCooldown || cooldown%5))) return 0;
        const auto generation = epoch.load();
        const auto source = caster->GetHandle(), victim = target->GetHandle();
        if (!source || !victim) return 0;
        const auto key = source.native_handle();
        trace = trace && logging && logging->load();
        {
            std::scoped_lock lock(gate);
            if (generation != epoch) return 0;
            auto& roll = knockRolls[key];
            if (serial < roll.serial) return 0;
            const float now = Now();
            if (serial == roll.serial) {
                if (roll.victim != victim || roll.kind != kind || roll.stage == KnockStage::Done) return 0;
                if (now >= roll.expires || !target->Is3DLoaded() || target->IsDead()) {
                    roll.stage = KnockStage::Done;
                    if (trace) SKSE::log::info("[Spray] knock unconfirmed target={:08X} cast={}",target->GetFormID(),serial);
                    return 0;
                }
                if (roll.stage == KnockStage::Checking) return -1;
                const auto state = target->AsActorState()->GetKnockState();
                if (roll.stage == KnockStage::Ready) {
                    if (state != RE::KNOCK_STATE_ENUM::kNormal || caster->IsDead()) {
                        roll.stage = KnockStage::Done;
                        return 0;
                    }
                    roll.stage = KnockStage::Pushed;
                    roll.expires = now + .8f;
                    return 2;
                }
                if (!Fell(target)) return -1;
                roll.stage = KnockStage::Done;
                ConfirmKnock(roll,now);
                if (trace) SKSE::log::info("[Spray] knock confirmed kind={} target={:08X} cast={} state={}",
                    kind,target->GetFormID(),serial,static_cast<int>(state));
                return 1;
            }
            roll = {serial,kind,victim,KnockStage::Done,now + .8f};
            if (const float wait = KnockWait(kind,victim.native_handle(),now,cooldown); wait > 0.f) {
                if (trace) SKSE::log::info("[Spray] knock cooling kind={} caster={:08X} target={:08X} remaining={:.2f}s",
                    kind,caster->GetFormID(),target->GetFormID(),wait);
                return 0;
            }
            if (slip) {
                static std::mt19937 rng(std::random_device{}());
                if (!chance || (chance < 100 && std::uniform_int_distribution<int>(1,100)(rng) > chance)) return 0;
            }
            roll.stage = KnockStage::Checking;
        }
        SKSE::GetTaskInterface()->AddTask([generation,source,victim,key,serial,kind,cooldown,strength,trace] {
            if (generation != epoch) return;
            const auto a = source.get(), b = victim.get();
            const auto* block = ReactionBlock(a.get(),b.get());
            const bool eligible = !block && CanPush(b.get());
            std::scoped_lock lock(gate);
            const auto it = knockRolls.find(key);
            if (generation != epoch || it == knockRolls.end() || it->second.serial != serial ||
                it->second.stage != KnockStage::Checking) return;
            const auto now = Now();
            const bool allow = eligible && now < it->second.expires && PushAvailable(it->second,now,cooldown);
            it->second.stage = allow ? KnockStage::Ready : KnockStage::Done;
            if (trace) SKSE::log::info("[Spray] knock kind={} caster={:08X} target={:08X} cast={} eligible={} allow={} strength={} block={}",
                kind,a ? a->GetFormID() : 0,b ? b->GetFormID() : 0,serial,eligible,allow,strength,block ? block : "none");
        });
        return -1;
    }

    // One reservation per victim, even when multiple Maids hit at once.
    float Impact(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* target, int delay, bool trace)
    {
        if (!caster || !target || caster == target || !impactSpell || impactSpell->effects.empty() ||
            delay < 5 || delay > 60 || delay%5) return 1.f;
        trace = trace && logging && logging->load();
        const bool friendly = !target->IsHostileToActor(caster);
        if (Massive(target)) {
            if (trace) SKSE::log::info("[Spray] stagger immune size target={:08X}",target->GetFormID());
            return 1.f;
        }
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
