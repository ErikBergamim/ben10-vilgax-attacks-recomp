// ben10_vilgax_attacks - ReXGlue Recompiled Project

#include <rex/rex_app.h>

#include "generated/default/ben10_vilgax_attacks_init.h"
#ifdef BEN10_USE_NATIVE_X_RENDERER
#include <native_x_renderer/native_x_renderer.h>
#include "native/ben10_native_x_renderer_profile.h"
#endif

class Ben10VilgaxAttacksApp : public rex::ReXApp {
 public:
  static std::unique_ptr<rex::ui::WindowedApp> Create(rex::ui::WindowedAppContext& context) {
    return std::unique_ptr<Ben10VilgaxAttacksApp>(
        new Ben10VilgaxAttacksApp(context));
  }

 protected:
  void OnPreSetup(rex::RuntimeConfig& config) override {
    // Keep the emulated Xenos plugin available as the synchronization and
    // fallback path. NativeXRenderer disables only host drawing after it has
    // a validated profile; it never replaces the guest runtime itself.
    if (config.gpu_plugin.empty()) {
      config.gpu_plugin = "xenos";
    }
  }

  void OnPostSetup() override {
    // ReXGlue's default title is inherited from the sample project used by
    // Glue2GPU. Keep the native window clearly identified as this game.
    if (window()) {
      window()->SetTitle("Ben 10: Alien Force - Vilgax Attacks");
    }
#ifdef BEN10_USE_NATIVE_X_RENDERER
    native_x_renderer::Initialize(ben10::native::RendererProfile(),
                                  runtime()->graphics_system(), window(),
                                  cache_root());
#endif
  }

 private:
  explicit Ben10VilgaxAttacksApp(rex::ui::WindowedAppContext& context)
      : rex::ReXApp(context, "ben10_vilgax_attacks", PPCImageConfig) {}
};

REX_DEFINE_APP(ben10_vilgax_attacks, Ben10VilgaxAttacksApp::Create)
