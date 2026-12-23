import net.fabricmc.api.ClientModInitializer;
import net.minecraft.client.Minecraft;
import net.minecraft.client.Screenshot;
import net.minecraft.core.registries.Registries;
import net.minecraft.world.Difficulty;
import net.minecraft.world.level.*;
import net.minecraft.world.level.levelgen.WorldOptions;
import net.minecraft.world.level.levelgen.presets.WorldPresets;
import net.irisshaders.iris.Iris;
import java.nio.file.*;
import java.util.*;
// First line may be  world:<folder name>|<seed>|<normal or flat>  (default: a new flat world, seed 1).
// A saved world with that name is opened as it is.  use:  right-clicks what the crosshair is on.  debug:chunks or debug:hitboxes  switches those lines on.
// plan.txt lines:  o:name|K=V,K=V   (V may be @min/@max/@flip)   c:file   spin:deg   gui:0|1   wait:   pack:zip
public class TagMod implements ClientModInitializer {
  static int ticks=0,start=-1,idx=-1,next=0; static List<String> plan; static boolean creating=false,done=false; static float spin=0; static String shot=null; static int shotAt=0; static String pack; static String fps=null; static int fpsAt=0; public static long frames=0,f0=0,n0=0;
  static void log(String s){ System.out.println("[TAGTEST] "+s); }
  static void cmd(String c){ var s=Minecraft.getInstance().getSingleplayerServer(); s.execute(()->s.getCommands().performPrefixedCommand(s.createCommandSourceStack(),c)); }
  static void cmds(String f) throws Exception { for(String l:Files.readAllLines(Path.of(f))) if(!l.isBlank()) cmd(l.trim()); }
  static void write(Map<String,String> o) throws Exception { var b=new StringBuilder(""); o.forEach((k,v)->b.append(k+"="+v+"\n")); Files.writeString(Path.of("shaderpacks",pack+".txt"),b.toString()); }
  static void apply(String spec) throws Exception { var o=new LinkedHashMap<String,String>(); var os=Iris.getCurrentPack().get().getShaderPackOptions().getOptionSet();
    for(String kv:spec.split(",")){ if(kv.isBlank()) continue; String k=kv.substring(0,kv.indexOf('=')),v=kv.substring(kv.indexOf('=')+1); var so=os.getStringOptions().get(k); var bo=os.getBooleanOptions().get(k);
      if(so==null&&bo==null) log("NOOPTION "+k);
      if(so!=null){ var a=so.getOption().getAllowedValues(); if(v.equals("@min")) v=a.get(0); if(v.equals("@max")) v=a.get(a.size()-1); if(!a.contains(v)) log("NOTALLOWED "+k+"="+v); }
      if(bo!=null&&v.equals("@flip")) v=""+!bo.getOption().getDefaultValue(); o.put(k,v); }
    write(o); Iris.reload(); if(!Iris.isPackInUseQuick()) log("BROKEN "+spec+" "+Iris.getStoredError().map(Object::toString).orElse("")); }
  static void list(){ var os=Iris.getCurrentPack().get().getShaderPackOptions().getOptionSet(); os.getBooleanOptions().forEach((k,v)->log("OPT "+k+" bool "+v.getOption().getDefaultValue())); os.getStringOptions().forEach((k,v)->log("OPT "+k+" "+v.getOption().getDefaultValue()+" "+v.getOption().getAllowedValues())); }
  public void onInitializeClient(){ try{ plan=Files.readAllLines(Path.of("plan.txt")).stream().map(String::trim).filter(x->!x.isBlank()&&!x.startsWith("#")).toList(); }catch(Exception e){throw new RuntimeException(e);} }
  public static void tick(){ try{ t(); }catch(Throwable e){ e.printStackTrace(); done=true; Minecraft.getInstance().stop(); } }
  static void t() throws Exception { Minecraft m=Minecraft.getInstance(); ticks++; if(done) return;
    if(ticks>12000){ log("timeout"); done=true; m.stop(); return; }
    if(m.level==null||m.player==null){ if(!creating && ticks>40){ creating=true;
        String[] w={"t"+System.currentTimeMillis(),"1","flat"}; if(plan.get(0).startsWith("world:")){ w=plan.get(0).substring(6).split("[|]"); idx=0; } final boolean flat=w[2].equals("flat");
        if(m.getLevelSource().levelExists(w[0])) m.createWorldOpenFlows().openWorld(w[0], ()->{}); else
        m.createWorldOpenFlows().createFreshLevel(w[0], new LevelSettings(w[0].startsWith("t1")?"t":w[0],GameType.CREATIVE,new LevelSettings.DifficultySettings(Difficulty.PEACEFUL,false,false),true,WorldDataConfiguration.DEFAULT), new WorldOptions(Long.parseLong(w[1]),!flat,false), r->r.lookupOrThrow(Registries.WORLD_PRESET).getOrThrow(flat?WorldPresets.FLAT:WorldPresets.NORMAL).value().createWorldDimensions(), null); } return; }
    if(spin!=0){ m.player.getAbilities().flying=true; m.player.setDeltaMovement(spin,0,0); }
    if(start<0){ start=ticks; next=ticks+20; return; }
    if(shot!=null && ticks>=shotAt){ final String n=shot; shot=null; Screenshot.grab(new java.io.File("."), n+".png", m.gameRenderer.mainRenderTarget(), 1, c->{}); }
    if(fps!=null){ if(ticks==fpsAt){ f0=frames; n0=System.nanoTime(); } if(ticks>=fpsAt+60){ log(String.format("FPS %s %.0f",fps,(frames-f0)*1e9/(System.nanoTime()-n0))); fps=null; } }
    if(ticks<next) return; idx++; if(idx>=plan.size()){ done=true; log("finished"); m.stop(); return; }
    String p=plan.get(idx); int d=5;
    if(p.startsWith("pack:")){ pack=p.substring(5); write(Map.of()); var c=Iris.getIrisConfig(); c.setShadersEnabled(true); c.setShaderPackName(pack); c.save(); Iris.reload(); log("pack "+Iris.isPackInUseQuick()); list(); d=30; }
    else if(p.startsWith("off:")){ var c=Iris.getIrisConfig(); c.setShadersEnabled(false); c.save(); Iris.reload(); shot=p.substring(4); shotAt=ticks+26; d=30; }
    else if(p.startsWith("o:")){ int i=p.indexOf('|'); apply(p.substring(i+1)); shot=p.substring(2,i); shotAt=ticks+22; d=25; }
    else if(p.startsWith("s:")){ shot=p.substring(2); shotAt=ticks+6; d=8; }
    else if(p.startsWith("f:")){ int i=p.indexOf('|'); if(i>=0) apply(p.substring(i+1)); fps=i<0?p.substring(2):p.substring(2,i); fpsAt=ticks+30; d=95; }
    else if(p.startsWith("c:")){ cmds(p.substring(2)); d=45; }
    else if(p.startsWith("use:")){ if(m.hitResult instanceof net.minecraft.world.phys.BlockHitResult h) m.gameMode.useItemOn(m.player, net.minecraft.world.InteractionHand.MAIN_HAND, h); d=25; }
    else if(p.startsWith("debug:")){ var e=m.debugEntries; var k=p.endsWith("chunks")?net.minecraft.client.gui.components.debug.DebugScreenEntries.CHUNK_BORDERS:net.minecraft.client.gui.components.debug.DebugScreenEntries.ENTITY_HITBOXES; if(!e.isCurrentlyEnabled(k)) e.toggleStatus(k); log("debug "+e.getCurrentlyEnabled()); }
    else if(p.startsWith("spin:")){ spin=Float.parseFloat(p.substring(5)); }
    else if(p.startsWith("look:")){ var a=p.substring(5).split(" "); m.player.setYRot(Float.parseFloat(a[0])); m.player.setXRot(Float.parseFloat(a[1])); }
    else if(p.startsWith("gui:")){ if((m.gui.hud.isHidden())!=p.endsWith("0")) m.gui.hud.toggle(); }
    next=ticks+d; }
}
