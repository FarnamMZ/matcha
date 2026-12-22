package tagmixin;
import org.lwjgl.glfw.GLFW; import org.spongepowered.asm.mixin.*; import org.spongepowered.asm.mixin.injection.*; import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;
@Mixin(com.mojang.blaze3d.opengl.GlBackend.class) public class HideWindow { @Inject(method="setWindowHints",at=@At("TAIL")) private void h(CallbackInfo c){ GLFW.glfwWindowHint(GLFW.GLFW_VISIBLE,0); GLFW.glfwWindowHint(GLFW.GLFW_FOCUSED,0); } }
