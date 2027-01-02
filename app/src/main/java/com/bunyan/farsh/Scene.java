package com.bunyan.farsh;
import android.content.Context; import android.opengl.*; import android.util.Log; import android.view.*;
import com.google.ar.core.*; import com.google.ar.core.exceptions.*;
import java.nio.FloatBuffer; import java.util.*; import javax.microedition.khronos.egl.EGLConfig; import javax.microedition.khronos.opengles.GL10;
/** AR scene. Everything except the volatile fields and post() is touched on the GL thread only. */
final class Scene implements GLSurfaceView.Renderer {
  static final class Item { String k,name; float w,d,h,el; float[] p={0,0,0}; float yaw; int col; Anchor an; FloatBuffer f,l; int fn,ln; boolean dirty=true;
    void build(){ List<float[]> b=Furniture.boxes(k,w,d,h); float[] a=Furniture.faces(b); f=Gl.fb(a); fn=a.length/4; float[] e=Gl.lineMesh(Furniture.edges(b)); l=Gl.fb(e); ln=e.length/8; dirty=false; }
    void model(float[] m){ Matrix.setIdentityM(m,0); Matrix.translateM(m,0,p[0],p[1]+el,p[2]); Matrix.rotateM(m,0,(float)Math.toDegrees(yaw),0,1,0); } }
  static final class Tape { float[] a,b; Anchor aa,ab; }
  interface Ui { void state(Item sel,int count,String hint,boolean floor); void msg(String s); }
  static final float[][] COL={{.72f,.68f,.93f},{.96f,.72f,.36f},{.50f,.74f,.93f},{.55f,.82f,.62f},{.95f,.95f,.95f},{.94f,.58f,.58f}};
  final Gl gl=new Gl(); final Ui ui; final Context cx; volatile Session ses; volatile boolean running,clean,demo; volatile int dims=2; volatile boolean tape;
  final List<Item> items=new ArrayList<>(); final List<Tape> tapes=new ArrayList<>(); Item sel; float[] tp; Anchor tpa; float[] hit; boolean haveFloor; float floorY; int rot; boolean geo=true;
  final float[] view=new float[16],proj=new float[16],vp=new float[16],inv=new float[16],cam=new float[3]; boolean tracking; String lastHint="?"; int lastCount=-1; float demoT=0; int nf;
  final float[] uvIn={-1,-1,1,-1,-1,1,1,1},uv=new float[8]; Frame frame;
  Scene(Context c,Ui u){cx=c;ui=u;}
  public void onSurfaceCreated(GL10 g,EGLConfig c){ gl.init(); for(Item i:items)i.dirty=true; }
  public void onSurfaceChanged(GL10 g,int w,int h){ fw=w;fh=h; layout(); }
  int fw=1,fh=1; volatile int oy=0; volatile boolean wide=true; CameraConfig normalCfg,wideCfg;
  /** wide: show the whole 9:16 camera picture instead of cropping its sides to fill a tall screen */
  void layout(){ gl.vw=fw; gl.vh=wide?Math.min(fh,Math.round(fw*16f/9)):fh; oy=(fh-gl.vh)/2; geo=true; GLES20.glViewport(0,fh-gl.vh-oy,gl.vw,gl.vh); }
  static double fov(Context c,CameraConfig k){ try{ android.hardware.camera2.CameraCharacteristics q=((android.hardware.camera2.CameraManager)c.getSystemService(Context.CAMERA_SERVICE)).getCameraCharacteristics(k.getCameraId()); float[] f=q.get(android.hardware.camera2.CameraCharacteristics.LENS_INFO_AVAILABLE_FOCAL_LENGTHS); android.util.SizeF z=q.get(android.hardware.camera2.CameraCharacteristics.SENSOR_INFO_PHYSICAL_SIZE); return Math.toDegrees(2*Math.atan(z.getWidth()/2/f[0])); }catch(Throwable t){ return 0; } }
  void lenses(Session s){ normalCfg=s.getCameraConfig(); wideCfg=normalCfg; double b=fov(cx,normalCfg)+8; try{ for(CameraConfig k:s.getSupportedCameraConfigs(new CameraConfigFilter(s))){ double f=fov(cx,k); if(f>b){b=f;wideCfg=k;} } }catch(Throwable t){ Log.e("farsh","lens",t); } Log.i("farsh","lens wide="+(wideCfg!=normalCfg)+" fov="+fov(cx,normalCfg)+"/"+fov(cx,wideCfg)); if(wide&&wideCfg!=normalCfg)s.setCameraConfig(wideCfg); }
  void setWide(boolean w){ wide=w; layout(); Session s=ses; if(s!=null&&running&&wideCfg!=normalCfg){ try{ s.pause(); s.setCameraConfig(w?wideCfg:normalCfg); s.resume(); }catch(Throwable t){ Log.e("farsh","wide",t); } } }
  public void onDrawFrame(GL10 g){ GLES20.glClearColor(0,0,0,1); GLES20.glDepthMask(true); GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT|GLES20.GL_DEPTH_BUFFER_BIT);
    String hint=null;
    try{
      if(demo){ GLES20.glEnable(GLES20.GL_SCISSOR_TEST); GLES20.glScissor(0,oy,gl.vw,gl.vh); GLES20.glClearColor(.62f,.60f,.57f,1); GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT); GLES20.glDisable(GLES20.GL_SCISSOR_TEST); Matrix.perspectiveM(proj,0,62,(float)gl.vw/gl.vh,.05f,40); demoT+=.01f; float sw=tape?(float)Math.sin(demoT)*.9f:0; Matrix.setLookAtM(view,0,.5f,1.65f,2.6f,sw,.35f,-.6f,0,1,0); tracking=true; haveFloor=true; floorY=0; cam[0]=.5f;cam[1]=1.65f;cam[2]=2.6f; }
      else { Session s=ses; if(s==null||!running) return; if(geo){ s.setDisplayGeometry(rot,gl.vw,gl.vh); geo=false; } s.setCameraTextureName(gl.camTex); frame=s.update(); if(frame.getTimestamp()==0) return;
        frame.transformCoordinates2d(Coordinates2d.OPENGL_NORMALIZED_DEVICE_COORDINATES,uvIn,Coordinates2d.TEXTURE_NORMALIZED,uv); gl.camera(uv);
        Camera c=frame.getCamera(); tracking=c.getTrackingState()==TrackingState.TRACKING;
        if(++nf%30==0)Log.i("farsh","f"+nf+" "+c.getTrackingState()+" "+c.getTrackingFailureReason()+" floor="+haveFloor+" planes="+s.getAllTrackables(Plane.class).size()+" t="+android.os.SystemClock.elapsedRealtime());
        if(!tracking){ TrackingFailureReason r=c.getTrackingFailureReason(); hint=r==TrackingFailureReason.INSUFFICIENT_LIGHT?"النور قليل، نوّر الأوضة":r==TrackingFailureReason.EXCESSIVE_MOTION?"حرّك الموبايل أبطأ":r==TrackingFailureReason.INSUFFICIENT_FEATURES?"وجّه الكاميرا على حاجة فيها تفاصيل، زي فواصل البلاط":"حرّك الموبايل ببطء على الأرض"; post(hint); return; }
        c.getViewMatrix(view,0); c.getProjectionMatrix(proj,0,.05f,40); c.getPose().getTranslation(cam,0);
        for(Item i:items) if(i.an!=null&&i.an.getTrackingState()==TrackingState.TRACKING) i.an.getPose().getTranslation(i.p,0);
        for(Tape t:tapes){ if(t.aa!=null&&t.aa.getTrackingState()==TrackingState.TRACKING)t.aa.getPose().getTranslation(t.a,0); if(t.ab!=null&&t.ab.getTrackingState()==TrackingState.TRACKING)t.ab.getPose().getTranslation(t.b,0); }
        if(tpa!=null&&tpa.getTrackingState()==TrackingState.TRACKING)tpa.getPose().getTranslation(tp,0); }
      Matrix.multiplyMM(vp,0,proj,0,view,0); Matrix.invertM(inv,0,vp,0);
      hit=aim(gl.vw/2f,gl.vh/2f,tape);
      hint=tape?(tp==null?"وجّه النقطة على أول القياس ودوس على الشاشة":"وجّهها على آخر القياس ودوس تاني"):!haveFloor?"حرّك الموبايل ببطء على الأرض لحد ما النقط تظهر":items.isEmpty()?"تمام، اختار قطعة من تحت":null;
      draw();
    }catch(CameraNotAvailableException e){ hint="الكاميرا مش متاحة، اقفل التطبيق وافتحه تاني"; }
    catch(NotTrackingException e){ hint="حرّك الموبايل ببطء على الأرض"; }
    catch(Throwable t){ Log.e("farsh","frame",t); }
    post(hint); }
  void post(String h){ String k=h==null?"":h; if(k.equals(lastHint)&&items.size()==lastCount)return; lastHint=k;lastCount=items.size(); ui.state(sel,items.size(),k,haveFloor); }
  void push(){ ui.state(sel,items.size(),lastHint,haveFloor); }

  // ---- rays and hits
  float[][] ray(float x,float y){ float nx=2*x/gl.vw-1,ny=1-2*y/gl.vh; float[] a=new float[4],b=new float[4]; Matrix.multiplyMV(a,0,inv,0,new float[]{nx,ny,-1,1},0); Matrix.multiplyMV(b,0,inv,0,new float[]{nx,ny,1,1},0); float[] o={a[0]/a[3],a[1]/a[3],a[2]/a[3]},d={b[0]/b[3]-o[0],b[1]/b[3]-o[1],b[2]/b[3]-o[2]}; float l=Matrix.length(d[0],d[1],d[2]); d[0]/=l;d[1]/=l;d[2]/=l; return new float[][]{o,d}; }
  static float[] atY(float[][] r,float y,float max){ if(Math.abs(r[1][1])<.03f)return null; float t=(y-r[0][1])/r[1][1]; if(t<0||t>max)return null; return new float[]{r[0][0]+r[1][0]*t,y,r[0][2]+r[1][2]*t}; }
  /** point under a screen position: detected floor first, then depth, then the known floor height */
  float[] aim(float x,float y,boolean any){ float[][] r=ray(x,y); if(!demo&&frame!=null){ float[] soft=null;
      for(HitResult h:frame.hitTest(x,y)){ Trackable t=h.getTrackable(); float[] p=h.getHitPose().getTranslation(); if(h.getDistance()>10)continue;
        if(t instanceof Plane){ Plane pl=(Plane)t; if(!pl.isPoseInPolygon(h.getHitPose()))continue; boolean up=pl.getType()==Plane.Type.HORIZONTAL_UPWARD_FACING;
          if(up){ if(!haveFloor||p[1]<floorY-.02f||Math.abs(p[1]-floorY)<.12f){ if(!haveFloor||items.isEmpty()||Math.abs(p[1]-floorY)<.12f)floorY=p[1]; haveFloor=true; } if(any||Math.abs(p[1]-floorY)<.12f)return p; }
          else if(any)return p; }
        else if(soft==null&&(t instanceof DepthPoint||t instanceof Point)){ float[] n=h.getHitPose().getYAxis(); if(any||(n[1]>.9f&&t instanceof DepthPoint&&cam[1]-p[1]>.6f)){ soft=p; } } }
      if(any){ float[] q=haveFloor?atY(r,floorY,10):null; if(soft!=null&&(q==null||dist(soft,r[0])<dist(q,r[0])-.1f))return soft; return q!=null?q:soft; }
      if(!haveFloor&&soft!=null&&soft[1]<cam[1]-.6f){ floorY=soft[1]; haveFloor=true; } }
    return haveFloor?atY(r,floorY,8):null; }
  static float dist(float[] a,float[] b){ return Matrix.length(a[0]-b[0],a[1]-b[1],a[2]-b[2]); }
  Anchor anchor(float[] p){ if(demo||ses==null||!tracking)return null; try{ return ses.createAnchor(Pose.makeTranslation(p[0],p[1],p[2])); }catch(Throwable t){ return null; } }
  void fix(Item i){ if(i.an!=null)i.an.detach(); i.an=anchor(i.p); }
  Item pick(float x,float y,float[] at){ float[][] r=ray(x,y); Item best=null; float bt=99; for(Item i:items){ float c=(float)Math.cos(-i.yaw),s=(float)Math.sin(-i.yaw); float ox=r[0][0]-i.p[0],oz=r[0][2]-i.p[2],oy=r[0][1]-i.p[1]-i.el; float[] o={c*ox+s*oz,oy,-s*ox+c*oz},d={c*r[1][0]+s*r[1][2],r[1][1],-s*r[1][0]+c*r[1][2]}; float pad=.04f; float[] lo={-i.w/2-pad,0,-i.d/2-pad},hi={i.w/2+pad,i.h+pad,i.d/2+pad}; float t0=0,t1=99; boolean ok=true;
      for(int k=0;k<3&&ok;k++){ if(Math.abs(d[k])<1e-6){ ok=o[k]>=lo[k]&&o[k]<=hi[k]; continue; } float a=(lo[k]-o[k])/d[k],b=(hi[k]-o[k])/d[k]; if(a>b){float z=a;a=b;b=z;} t0=Math.max(t0,a);t1=Math.min(t1,b); ok=t0<=t1; }
      if(ok&&t0<bt){bt=t0;best=i;} } if(best!=null&&at!=null){ for(int k=0;k<3;k++)at[k]=r[0][k]+r[1][k]*bt; } return best; }

  // ---- actions (GL thread)
  float snap(float y,Item me){ for(Item i:items) if(i!=me){ double q=Math.PI/2,df=y-i.yaw,n=Math.rint(df/q)*q; if(Math.abs(df-n)<Math.toRadians(7))return (float)(i.yaw+n); break; } return y; }
  void add(Object[] t){ float[] p=hit!=null?hit:null; if(p==null){ ui.msg("لسه مش شايف الأرض، وجّه الكاميرا على الأرض وحرّكها ببطء"); return; } Item i=new Item(); i.k=(String)t[0]; i.name=(String)t[1]; i.w=(int)t[2]/100f; i.d=(int)t[3]/100f; i.h=(int)t[4]/100f; i.el=(int)t[5]/100f; i.p=new float[]{p[0],floorY,p[2]}; i.yaw=snap((float)Math.atan2(cam[0]-p[0],cam[2]-p[2]),i); i.col=sel!=null?sel.col:items.isEmpty()?0:items.get(items.size()-1).col; items.add(i); fix(i); sel=i; push(); }
  void dup(){ if(sel==null)return; Item s=sel,i=new Item(); i.k=s.k;i.name=s.name;i.w=s.w;i.d=s.d;i.h=s.h;i.el=s.el;i.col=s.col;i.yaw=s.yaw; float o=s.w+.05f; i.p=new float[]{s.p[0]+(float)Math.cos(s.yaw)*o,s.p[1],s.p[2]-(float)Math.sin(s.yaw)*o}; items.add(i); fix(i); sel=i; push(); }
  void del(){ if(sel==null)return; if(sel.an!=null)sel.an.detach(); items.remove(sel); sel=null; push(); }
  void clear(){ for(Item i:items)if(i.an!=null)i.an.detach(); items.clear(); for(Tape t:tapes){if(t.aa!=null)t.aa.detach();if(t.ab!=null)t.ab.detach();} tapes.clear(); dropTp(); sel=null; push(); }
  void dropTp(){ if(tpa!=null)tpa.detach(); tpa=null; tp=null; }
  void turn(float a){ if(sel!=null)sel.yaw+=a; }
  void size(Item i,float w,float d,float h,float el){ i.w=w;i.d=d;i.h=h;i.el=el;i.dirty=true; push(); }
  void color(){ if(sel!=null)sel.col=(sel.col+1)%COL.length; }
  void undoTape(){ if(tp!=null)dropTp(); else if(!tapes.isEmpty()){ Tape t=tapes.remove(tapes.size()-1); if(t.aa!=null)t.aa.detach(); if(t.ab!=null)t.ab.detach(); } }
  void tap(float x,float y){ if(!tracking)return; if(tape){ if(hit==null){ui.msg("قرّب من الحاجة شوية");return;} if(tp==null){ tp=hit.clone(); tpa=anchor(tp); } else { Tape t=new Tape(); t.a=tp;t.aa=tpa;t.b=hit.clone();t.ab=anchor(t.b); tapes.add(t); tp=null;tpa=null; } return; }
    sel=pick(x,y,null); push(); }
  float grabY; float[] grab; boolean moved;
  void down(float x,float y){ grab=null; moved=false; if(!tracking||tape||clean)return; float[] at=new float[3]; Item i=pick(x,y,at); if(i==null)return; if(i!=sel){sel=i;push();} grabY=at[1]; if(Math.abs(cam[1]-grabY)<.25f)grabY=i.p[1]; float[] q=atY(ray(x,y),grabY,12); if(q!=null)grab=new float[]{i.p[0]-q[0],i.p[2]-q[2]}; }
  void move(float x,float y){ if(grab==null||sel==null||!tracking)return; float[] q=atY(ray(x,y),grabY,12); if(q==null)return; if(sel.an!=null){sel.an.detach();sel.an=null;} sel.p[0]=q[0]+grab[0]; sel.p[2]=q[2]+grab[1]; moved=true; }
  void up(){ if(sel!=null&&moved)fix(sel); grab=null; moved=false; }
  void endTurn(){ if(sel!=null)sel.yaw=snap(sel.yaw,sel); }

  // ---- drawing
  static String cm(float m){ int c=Math.round(m*100); return c+" cm"; }
  void draw(){ GLES20.glEnable(GLES20.GL_DEPTH_TEST); GLES20.glDepthFunc(GLES20.GL_LEQUAL); GLES20.glDisable(GLES20.GL_CULL_FACE); GLES20.glEnable(GLES20.GL_BLEND); float dn=gl.dens; float[] m=new float[16],mv=new float[16];
    if(!clean&&hit!=null){ float[] d=new float[81*4]; int n=0; for(int a=-4;a<=4;a++)for(int b=-4;b<=4;b++){ float r=(float)Math.hypot(a,b)/4.6f; d[n++]=hit[0]+a*.045f; d[n++]=hit[1]+.004f; d[n++]=hit[2]+b*.045f; d[n++]=Math.max(0,1-r); }
      GLES20.glDepthMask(false); if(!tape)gl.dots(d,vp,new float[]{1,1,1,.9f},gl.vh*.016f); else { GLES20.glDisable(GLES20.GL_DEPTH_TEST); gl.dots(new float[]{hit[0],hit[1],hit[2],1},vp,new float[]{.94f,.65f,.23f,1},gl.vh*.05f); GLES20.glEnable(GLES20.GL_DEPTH_TEST);} GLES20.glDepthMask(true); }
    GLES20.glColorMask(false,false,false,false); for(Item i:items){ if(i.dirty)i.build(); i.model(m); Matrix.multiplyMM(mv,0,vp,0,m,0); gl.faces(i.f,i.fn,mv,new float[]{0,0,0,1}); } GLES20.glColorMask(true,true,true,true); GLES20.glDepthMask(false);
    for(Item i:items){ i.model(m); Matrix.multiplyMM(mv,0,vp,0,m,0); float[] c=COL[i.col]; gl.faces(i.f,i.fn,mv,new float[]{c[0],c[1],c[2],.84f}); boolean s=i==sel&&!clean; gl.lines(i.l,i.ln,mv,s?new float[]{1f,.73f,.25f,1}:new float[]{1,1,1,1},(s?2f:1.5f)*dn,.0012f); }
    GLES20.glDepthMask(true);
    if(dims>0) for(Item i:items){ if(dims==1&&i!=sel)continue; i.model(m); dim(i,m); }
    GLES20.glDisable(GLES20.GL_DEPTH_TEST); float[] o={.94f,.65f,.23f,1}; List<float[]> l=new ArrayList<>(); for(Tape t:tapes)l.add(seg(t.a,t.b)); if(tape&&tp!=null&&hit!=null)l.add(seg(tp,hit)); gl.lines(l,vp,o,2.5f*dn,0);
    for(Tape t:tapes)gl.label(cm(dist(t.a,t.b)),true,t.a,t.b,vp); if(tape&&tp!=null&&hit!=null&&dist(tp,hit)>.02f)gl.label(cm(dist(tp,hit)),true,tp,hit,vp); }
  static float[] seg(float[] a,float[] b){ return new float[]{a[0],a[1],a[2],b[0],b[1],b[2]}; }
  void dim(Item i,float[] m){ float[] c=new float[4],im=new float[16]; Matrix.invertM(im,0,m,0); Matrix.multiplyMV(c,0,im,0,new float[]{cam[0],cam[1],cam[2],1},0); float X=i.w/2,Z=i.d/2,g=.07f,y=.012f; float sz=c[2]>=0?1:-1,sx=c[0]>=0?1:-1; 
    float[][] s={{-X,y,sz*(Z+g),X,y,sz*(Z+g)},{sx*(X+g),y,-Z,sx*(X+g),y,Z},{-sx*(X+.05f),0,sz*Z,-sx*(X+.05f),i.h,sz*Z}}; float[] v={i.w,i.d,i.h}; List<float[]> l=new ArrayList<>(); float[] mv=new float[16]; Matrix.multiplyMM(mv,0,vp,0,m,0);
    for(int k=0;k<3;k++){ float[] e=s[k]; l.add(e); float L=v[k],a=Math.min(.045f,L*.2f),u=a*.55f; for(int q=0;q<2;q++){ float[] t=q==0?new float[]{e[0],e[1],e[2]}:new float[]{e[3],e[4],e[5]}; float dr=q==0?1:-1; for(int z=-1;z<2;z+=2){ float[] r=k==0?new float[]{t[0]+dr*a,t[1],t[2]+z*u}:k==1?new float[]{t[0]+z*u,t[1],t[2]+dr*a}:new float[]{t[0]+z*u,t[1]+dr*a,t[2]}; l.add(seg(t,r)); } } }
    GLES20.glDepthMask(false); gl.lines(l,mv,new float[]{1,1,1,1},1.6f*gl.dens,.0008f);
    GLES20.glDepthMask(false); for(int k=0;k<3;k++){ float[] a=new float[4],b=new float[4]; Matrix.multiplyMV(a,0,m,0,new float[]{s[k][0],s[k][1],s[k][2],1},0); Matrix.multiplyMV(b,0,m,0,new float[]{s[k][3],s[k][4],s[k][5],1},0); gl.label(cm(v[k]),i==sel&&!clean,a,b,vp); } GLES20.glDepthMask(true); }
}
