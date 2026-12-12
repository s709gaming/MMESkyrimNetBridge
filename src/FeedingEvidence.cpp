#include "../include/FeedingEvidence.h"

#include <RE/A/Actor.h>
#include <RE/B/BSAnimationGraphManager.h>
#include <RE/B/BSResourceNiBinaryStream.h>
#include <RE/B/BShkbAnimationGraph.h>
#include <RE/H/hkbBehaviorGraph.h>
#include <RE/H/hkbClipGenerator.h>
#include <RE/H/hkbNode.h>
#include <RE/RTTI.h>
#include <RE/N/NativeFunction.h>
#include <RE/T/TESNPC.h>

namespace MME::Feeding
{
    // Read only the named resources from the game's current load order.
    static std::string ReadBehavior(const std::string& file)
    {
        RE::BSResourceNiBinaryStream stream("meshes\\actors\\character\\" + file);
        if (!stream.good() || !stream.stream || stream.stream->totalSize > 8 * 1024 * 1024) {
            return {};
        }
        const auto size = stream.stream->totalSize;
        std::string bytes(size, '\0');
        if (!size || !stream.read(bytes.data(), size)) {
            return {};
        }
        return bytes;
    }

    // Inspect the current graph under its update lock. No nodes escape the lock.
    static std::string Sample(RE::Actor* actor, const std::vector<std::string>& names)
    {
        RE::BSAnimationGraphManagerPtr manager;
        if (REL::Module::IsVR() || !actor || !actor->Is3DLoaded() || !actor->GetAnimationGraphManager(manager) || !manager) {
            return "unknown";
        }
        auto& state = manager->GetRuntimeData();
        const RE::BSSpinLockGuard guard(state.updateLock);
        if (state.activeGraph >= manager->graphs.size()) {
            return "unknown";
        }
        const auto& graph = manager->graphs[state.activeGraph];
        const auto* behavior = graph ? graph->behaviorGraph : nullptr;
        const auto* nodes = behavior ? behavior->activeNodes : nullptr;
        if (!nodes || !nodes->data() || nodes->size() <= 0 || nodes->size() > 4096) {
            return "unknown";
        }
        for (const auto& entry : *nodes) {
            const auto* node = entry.nodeTemplate;
            if (!node || !node->name.data()) {
                continue;
            }
            const std::string_view label(node->name.data());
            if (Matches(label, names)) {
                return "matched";
            }
            if (label.starts_with("OAnims_AnimClip")) {
                const auto* clip = skyrim_cast<const RE::hkbClipGenerator*>(node);
                if (clip && clip->animationName.data() && MatchesFile(clip->animationName.data(), names)) {
                    return "matched";
                }
            }
        }
        return "not_seen";
    }

    RE::BSFixedString Inspect(RE::StaticFunctionTag*, RE::BSFixedString pose, bool ostim, bool variant,
        RE::Actor* source, RE::Actor* drinker, bool playing)
    {
        if (pose.empty()) {
            return "|assets=unknown";
        }
        const auto clips = Clips(_stricmp(pose.c_str(), "Shadowman") == 0 ? "Shadowman" :
            _stricmp(pose.c_str(), "Original") == 0 ? "Original" : "", ostim, variant);
        if (clips.source.empty()) {
            return "|assets=unknown";
        }
        std::string result;
        if (playing) {
            result = "|sourceNode=" + Sample(source, clips.source) + "|drinkerNode=" + Sample(drinker, clips.drinker);
        }
        std::string missing;
        for (const auto* role : { &clips.source, &clips.drinker }) {
            for (const auto& name : *role) {
                RE::BSResourceNiBinaryStream stream("meshes\\actors\\character\\animations\\" + clips.folder + name + ".hkx");
                if (!stream.good() || !stream.stream || !stream.stream->totalSize) {
                    if (!missing.empty()) {
                        missing += ",";
                    }
                    missing += name + ".hkx";
                }
            }
        }
        result += missing.empty() ? "|assets=found" : "|assets=missing|missingFiles=" + missing;
        result += "|masterReferences=" + References(ReadBehavior("behaviors\\0_master.hkx"), clips);
        if (!clips.behavior.empty()) {
            result += "|packReferences=" + References(ReadBehavior("behaviors\\" + clips.behavior), clips);
        }
        // A pack can be present while the generated character files still predate it.
        const auto project = [](RE::Actor* actor) -> std::string {
            const auto* base = actor ? actor->GetActorBase() : nullptr;
            if (!base) {
                return {};
            }
            return base->GetSex() == RE::SEX::kFemale ?
                "characters female\\defaultfemale.hkx" : "characters\\defaultmale.hkx";
        };
        const auto first = project(source);
        const auto second = project(drinker);
        const auto firstRefs = first.empty() ? "unknown" : References(ReadBehavior(first), clips);
        result += "|sourceReferences=" + firstRefs;
        result += "|drinkerReferences=";
        result += first == second ? firstRefs : second.empty() ? "unknown" : References(ReadBehavior(second), clips);
        return RE::BSFixedString(result);
    }
}
