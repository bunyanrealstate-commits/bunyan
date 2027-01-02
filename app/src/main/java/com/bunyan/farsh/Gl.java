package com.bunyan.farsh;
import android.graphics.*; import android.opengl.*; import android.opengl.Matrix; import java.nio.*; import java.util.*;
/** Small GL toolkit: faces, thick lines, pill labels, dots, camera picture. */
final class Gl {
  int pFace,pLine,pLab,pDot,pCam,camTex=-1; int vw=1,vh=1; float dens=2; Typeface tf;
  final Map<String,int[]> labs=new HashMap<>();
  static int prog(String v,String f){ int p=GLES20.glCreateProgram(); for(int i=0;i<2;i++){ int s=GLES20.glCreateShader(i==0?GLES20.GL_VERTEX_SHADER:GLES20.GL_FRAGMENT_SHADER); GLES20.glShaderSource(s,i==0?v:f); GLES20.glCompileShader(s);
      int[] ok=new int[1]; GLES20.glGetShaderiv(s,GLES20.GL_COMPILE_STATUS,ok,0); if(ok[0]==0) throw new RuntimeException("shader "+GLES20.glGetShaderInfoLog(s)); GLES20.glAttachShader(p,s);} 
    GLES20.glLinkProgram(p); int[] ok=new int[1]; GLES20.glGetProgramiv(p,GLES20.GL_LINK_STATUS,ok,0); if(ok[0]==0) throw new RuntimeException("link "+GLES20.glGetProgramInfoLog(p)); return p; }
  static FloatBuffer fb(float[] a){ FloatBuffer f=ByteBuffer.allocateDirect(a.length*4).order(ByteOrder.nativeOrder()).asFloatBuffer(); f.put(a); f.position(0); return f; }
  void init(){ labs.clear();
    pFace=prog("uniform mat4 m;attribute vec4 a;varying float s;void main(){s=a.w;gl_Position=m*vec4(a.xyz,1.);}","precision mediump float;varying float s;uniform vec4 c;void main(){gl_FragColor=vec4(c.rgb*s,c.a);}");
    pLine=prog("uniform mat4 m;uniform vec2 vp;uniform float w;uniform float bias;attribute vec3 a;attribute vec3 b;attribute vec2 s;void main(){vec4 p=m*vec4(a,1.),q=m*vec4(b,1.);float n=.06;if(p.w<n&&q.w>n)p=mix(p,q,(n-p.w)/(q.w-p.w));else if(q.w<n&&p.w>n)q=mix(q,p,(n-q.w)/(p.w-q.w));"
      +"vec2 d=q.xy/q.w*vp-p.xy/p.w*vp;float l=length(d);d=l>.0001?d/l:vec2(1.,0.);vec4 r=s.x<.5?p:q;r.xy+=(vec2(-d.y,d.x)*s.y+d*(s.x*2.-1.)*.5)*w/vp*r.w;r.z-=bias*r.w;gl_Position=r;}","precision mediump float;uniform vec4 c;void main(){gl_FragColor=c;}");
    pLab=prog("attribute vec4 a;uniform float z;varying vec2 t;void main(){t=a.zw;gl_Position=vec4(a.xy,z,1.);}","precision mediump float;varying vec2 t;uniform sampler2D x;void main(){gl_FragColor=texture2D(x,t);}");
    pDot=prog("uniform mat4 m;uniform float z;attribute vec4 a;varying float s;void main(){s=a.w;gl_Position=m*vec4(a.xyz,1.);gl_PointSize=clamp(z/gl_Position.w,2.,40.);}","precision mediump float;varying float s;uniform vec4 c;void main(){float r=length(gl_PointCoord-.5);if(r>.5)discard;gl_FragColor=vec4(c.rgb,c.a*s);}");
    pCam=prog("attribute vec4 a;varying vec2 t;void main(){t=a.zw;gl_Position=vec4(a.xy,1.,1.);}","#extension GL_OES_EGL_image_external : require\nprecision mediump float;varying vec2 t;uniform samplerExternalOES x;void main(){gl_FragColor=texture2D(x,t);}");
    int[] t=new int[1]; GLES20.glGenTextures(1,t,0); camTex=t[0]; int E=GLES11Ext.GL_TEXTURE_EXTERNAL_OES; GLES20.glBindTexture(E,camTex);
    GLES20.glTexParameteri(E,GLES20.GL_TEXTURE_MIN_FILTER,GLES20.GL_LINEAR); GLES20.glTexParameteri(E,GLES20.GL_TEXTURE_MAG_FILTER,GLES20.GL_LINEAR); GLES20.glTexParameteri(E,GLES20.GL_TEXTURE_WRAP_S,GLES20.GL_CLAMP_TO_EDGE); GLES20.glTexParameteri(E,GLES20.GL_TEXTURE_WRAP_T,GLES20.GL_CLAMP_TO_EDGE);
    GLES20.glBlendFunc(GLES20.GL_SRC_ALPHA,GLES20.GL_ONE_MINUS_SRC_ALPHA); }
  void camera(float[] uv){ float[] v=new float[16]; float[] xy={-1,-1,1,-1,-1,1,1,1}; for(int i=0;i<4;i++){v[i*4]=xy[i*2];v[i*4+1]=xy[i*2+1];v[i*4+2]=uv[i*2];v[i*4+3]=uv[i*2+1];}
    GLES20.glDisable(GLES20.GL_DEPTH_TEST); GLES20.glDepthMask(false); GLES20.glDisable(GLES20.GL_BLEND); GLES20.glUseProgram(pCam); GLES20.glActiveTexture(GLES20.GL_TEXTURE0); GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES,camTex);
    int a=GLES20.glGetAttribLocation(pCam,"a"); GLES20.glEnableVertexAttribArray(a); GLES20.glVertexAttribPointer(a,4,GLES20.GL_FLOAT,false,0,fb(v)); GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP,0,4); GLES20.glDisableVertexAttribArray(a); GLES20.glDepthMask(true); }
  void faces(FloatBuffer f,int n,float[] m,float[] c){ GLES20.glUseProgram(pFace); int a=GLES20.glGetAttribLocation(pFace,"a"); GLES20.glUniformMatrix4fv(GLES20.glGetUniformLocation(pFace,"m"),1,false,m,0); GLES20.glUniform4fv(GLES20.glGetUniformLocation(pFace,"c"),1,c,0);
    GLES20.glEnableVertexAttribArray(a); f.position(0); GLES20.glVertexAttribPointer(a,4,GLES20.GL_FLOAT,false,0,f); GLES20.glDrawArrays(GLES20.GL_TRIANGLES,0,n); GLES20.glDisableVertexAttribArray(a); }
  static float[] lineMesh(List<float[]> l){ float[] o=new float[l.size()*48]; int n=0; float[][] s={{0,-1},{1,-1},{1,1},{0,-1},{1,1},{0,1}}; for(float[] e:l) for(float[] k:s){ for(int i=0;i<6;i++)o[n++]=e[i]; o[n++]=k[0];o[n++]=k[1]; } return o; }
  void lines(FloatBuffer f,int n,float[] m,float[] c,float w,float bias){ GLES20.glUseProgram(pLine); GLES20.glUniformMatrix4fv(GLES20.glGetUniformLocation(pLine,"m"),1,false,m,0); GLES20.glUniform4fv(GLES20.glGetUniformLocation(pLine,"c"),1,c,0);
    GLES20.glUniform2f(GLES20.glGetUniformLocation(pLine,"vp"),vw,vh); GLES20.glUniform1f(GLES20.glGetUniformLocation(pLine,"w"),w); GLES20.glUniform1f(GLES20.glGetUniformLocation(pLine,"bias"),bias);
    String[] k={"a","b","s"}; int[] z={3,3,2},of={0,3,6}; int[] at=new int[3]; for(int i=0;i<3;i++){ at[i]=GLES20.glGetAttribLocation(pLine,k[i]); f.position(of[i]); GLES20.glEnableVertexAttribArray(at[i]); GLES20.glVertexAttribPointer(at[i],z[i],GLES20.GL_FLOAT,false,32,f);} 
    GLES20.glDrawArrays(GLES20.GL_TRIANGLES,0,n); for(int i:at)GLES20.glDisableVertexAttribArray(i); }
  void lines(List<float[]> l,float[] m,float[] c,float w,float bias){ if(l.isEmpty())return; float[] a=lineMesh(l); lines(fb(a),a.length/8,m,c,w,bias); }
  void dots(float[] p,float[] m,float[] c,float size){ GLES20.glUseProgram(pDot); GLES20.glUniformMatrix4fv(GLES20.glGetUniformLocation(pDot,"m"),1,false,m,0); GLES20.glUniform4fv(GLES20.glGetUniformLocation(pDot,"c"),1,c,0); GLES20.glUniform1f(GLES20.glGetUniformLocation(pDot,"z"),size);
    int a=GLES20.glGetAttribLocation(pDot,"a"); GLES20.glEnableVertexAttribArray(a); GLES20.glVertexAttribPointer(a,4,GLES20.GL_FLOAT,false,0,fb(p)); GLES20.glDrawArrays(GLES20.GL_POINTS,0,p.length/4); GLES20.glDisableVertexAttribArray(a); }
  int[] tex(String s,boolean hot){ String key=(hot?"*":"")+s; int[] r=labs.get(key); if(r!=null)return r; if(labs.size()>120){ for(int[] v:labs.values())GLES20.glDeleteTextures(1,v,0); labs.clear(); }
    Paint p=new Paint(Paint.ANTI_ALIAS_FLAG); p.setTypeface(tf); p.setTextSize(64); float w=p.measureText(s); int W=(int)w+64,H=92; Bitmap b=Bitmap.createBitmap(W,H,Bitmap.Config.ARGB_8888); Canvas c=new Canvas(b);
    p.setColor(hot?0xFFF0A63A:0xFFFFFFFF); c.drawRoundRect(2,2,W-2,H-2,26,26,p); p.setColor(0xFF1B1828); Paint.FontMetrics fm=p.getFontMetrics(); c.drawText(s,32,H/2f-(fm.ascent+fm.descent)/2,p);
    int[] t=new int[1]; GLES20.glGenTextures(1,t,0); GLES20.glBindTexture(GLES20.GL_TEXTURE_2D,t[0]); GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D,GLES20.GL_TEXTURE_MIN_FILTER,GLES20.GL_LINEAR); GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D,GLES20.GL_TEXTURE_MAG_FILTER,GLES20.GL_LINEAR);
    GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D,GLES20.GL_TEXTURE_WRAP_S,GLES20.GL_CLAMP_TO_EDGE); GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D,GLES20.GL_TEXTURE_WRAP_T,GLES20.GL_CLAMP_TO_EDGE); GLUtils.texImage2D(GLES20.GL_TEXTURE_2D,0,b,0); b.recycle(); r=new int[]{t[0],W,H}; labs.put(key,r); return r; }
  /** pill at middle of a-b (world), turned along the line */
  void label(String s,boolean hot,float[] a,float[] b,float[] vp){ float[] p=new float[4],q=new float[4],m=new float[4]; Matrix.multiplyMV(p,0,vp,0,new float[]{a[0],a[1],a[2],1},0); Matrix.multiplyMV(q,0,vp,0,new float[]{b[0],b[1],b[2],1},0);
    for(int i=0;i<4;i++)m[i]=(p[i]+q[i])/2; if(m[3]<.15f||p[3]<.05f||q[3]<.05f)return; float near=Math.max(.08f,m[3]-.14f),zn=(m[2]-(m[3]-near)*1.0025f)/near; float cx=m[0]/m[3]*vw/2,cy=m[1]/m[3]*vh/2; if(Math.abs(cx)>vw*.7||Math.abs(cy)>vh*.7)return;
    float dx=q[0]/q[3]*vw-p[0]/p[3]*vw,dy=q[1]/q[3]*vh-p[1]/p[3]*vh,l=(float)Math.hypot(dx,dy); if(l<1)return; dx/=l;dy/=l; if(dx<-.02f){dx=-dx;dy=-dy;}
    int[] t=tex(s,hot); float hpx=Math.max(13*dens,Math.min(26*dens,46*dens/m[3])),hw=hpx*t[1]/t[2]/2,hh=hpx/2; float[] v=new float[16]; float[][] k={{-1,-1,0,1},{1,-1,1,1},{-1,1,0,0},{1,1,1,0}};
    for(int i=0;i<4;i++){ float x=k[i][0]*hw,y=k[i][1]*hh; v[i*4]=(cx+x*dx-y*dy)/vw*2; v[i*4+1]=(cy+x*dy+y*dx)/vh*2; v[i*4+2]=k[i][2]; v[i*4+3]=k[i][3]; }
    GLES20.glUseProgram(pLab); GLES20.glActiveTexture(GLES20.GL_TEXTURE0); GLES20.glBindTexture(GLES20.GL_TEXTURE_2D,t[0]); GLES20.glUniform1f(GLES20.glGetUniformLocation(pLab,"z"),Math.max(-1,Math.min(.9999f,zn))); int at=GLES20.glGetAttribLocation(pLab,"a"); GLES20.glBlendFunc(GLES20.GL_ONE,GLES20.GL_ONE_MINUS_SRC_ALPHA); GLES20.glEnableVertexAttribArray(at); GLES20.glVertexAttribPointer(at,4,GLES20.GL_FLOAT,false,0,fb(v)); GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP,0,4); GLES20.glDisableVertexAttribArray(at); GLES20.glBlendFunc(GLES20.GL_SRC_ALPHA,GLES20.GL_ONE_MINUS_SRC_ALPHA); }
}
