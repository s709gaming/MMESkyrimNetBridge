#include "../include/NativeRegression.h"
#include "../include/NativeRegressionChecks.h"
#include "../include/Diagnostics.h"

namespace MME::NativeRegression
{
    namespace
    {
        std::mutex gate;
        Session session;

        int Begin(RE::StaticFunctionTag*)
        {
            std::scoped_lock lock(gate);
            Diagnostics::RecordRegression("null");
            return session.Begin();
        }

        std::vector<int> Run(RE::StaticFunctionTag*, int runId)
        {
            std::scoped_lock lock(gate);
            return session.Run(runId);
        }

        bool Finish(RE::StaticFunctionTag*, int runId, int total, int failed, int failedChecks)
        {
            std::scoped_lock lock(gate);
            const auto result = session.Finish(runId, total, failed, failedChecks);
            if (result.is_null()) return false;
            Diagnostics::RecordRegression(result.dump());
            return true;
        }
    }

    void Reset()
    {
        std::scoped_lock lock(gate);
        session.Reset();
        Diagnostics::RecordRegression("null");
    }

    void Register(RE::BSScript::IVirtualMachine* vm)
    {
        vm->RegisterFunction("BeginNativeRegression", "MMEExtensionsNative", Begin, true);
        vm->RegisterFunction("RunNativeRegression", "MMEExtensionsNative", Run, true);
        vm->RegisterFunction("FinishNativeRegression", "MMEExtensionsNative", Finish, true);
    }
}
