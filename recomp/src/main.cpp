// ben10_vilgax_attacks - ReXGlue Recompiled Project

#include <rex/app/title_app.h>
#include <rex/gpu/native_guest_output.h>
#include <rex/kernel/title_exit.h>
#include <rex/kernel/title_runtime.h>

#include <cstdlib>

#include "generated/default/ben10_vilgax_attacks_init.h"

namespace {

bool RenderNativeOutputSmokeTest(const rex::gpu::NativeGuestOutputRenderContext& context,
                                 void*) {
  // This is intentionally a startup opt-in while the native rendering path is
  // being brought up. With the variable unset, the callback yields every frame
  // and the existing Xenos renderer remains fully in control.
  const char* enabled = std::getenv("BEN10_NATIVE_CLEAR_TEST");
  if (enabled == nullptr || enabled[0] != '1' || context.draw_test_triangle == nullptr) {
    return false;
  }
  return context.draw_test_triangle(context.command_context);
}

}  // namespace

class Ben10VilgaxAttacksApp : public rex::app::TitleApp {
 public:
  Ben10VilgaxAttacksApp() : TitleApp("ben10_vilgax_attacks", kPPCImageConfig) {}

 protected:
  rex::Result<void> OnTitleLaunch(rex::kernel::TitleRuntime& title) override {
    const char* enabled = std::getenv("BEN10_NATIVE_CLEAR_TEST");
    rex::gpu::SetNativeGuestOutputRenderer(
        enabled != nullptr && enabled[0] == '1' ? &RenderNativeOutputSmokeTest : nullptr, nullptr);
    return TitleApp::OnTitleLaunch(title);
  }

  void OnTitleExit(rex::kernel::TitleExitReason reason) override {
    rex::gpu::SetNativeGuestOutputRenderer(nullptr, nullptr);
    TitleApp::OnTitleExit(reason);
  }
};

REX_TITLE_APP(Ben10VilgaxAttacksApp)
