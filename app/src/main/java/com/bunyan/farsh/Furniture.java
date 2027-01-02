package com.bunyan.farsh;
import java.util.*;
/** Furniture shapes built from boxes, in metres. Origin: floor centre, +z = front. */
final class Furniture {
  // key, Arabic name, default w,d,h (cm), height above floor (cm)
  static final Object[][] T={
    {"bed","سرير كبير",160,200,100,0},{"bed","سرير كينج",180,200,110,0},{"bed","سرير مفرد",90,190,90,0},
    {"ward3","دولاب 3 ضلف",150,60,210,0},{"ward2","دولاب ضلفتين",100,58,200,0},{"ward4","دولاب 4 ضلف",200,60,220,0},
    {"night","كومودينو",45,40,50,0},{"dresser","تسريحة أدراج",100,45,80,0},
    {"sofa3","كنبة 3",210,90,82,0},{"sofa2","كنبة 2",155,88,82,0},{"sofa1","كرسي أنتريه",90,85,82,0},{"sofaL","ركنة L",250,165,82,0},
    {"coffee","ترابيزة وسط",100,55,42,0},{"table","ترابيزة سفرة",120,75,75,0},{"chair","كرسي",45,50,90,0},
    {"tvst","ترابيزة تلفزيون",150,40,50,0},{"tv","تلفزيون 55",123,6,71,95},{"desk","مكتب",120,60,75,0},{"shelf","مكتبة رفوف",80,30,180,0},
    {"fridge","تلاجة",70,70,175,0},{"washer","غسالة",60,60,85,0},{"cooker","بوتاجاز",60,60,88,0},{"box","مقاس حر",50,50,50,0}};
  static void b(List<float[]> l,double x0,double x1,double y0,double y1,double z0,double z1){
    if(x1-x0>.001&&y1-y0>.001&&z1-z0>.001) l.add(new float[]{(float)x0,(float)y0,(float)z0,(float)x1,(float)y1,(float)z1}); }
  static List<float[]> boxes(String k,double w,double d,double h){
    List<float[]> l=new ArrayList<>(); double X=w/2,Z=d/2;
    if(k.equals("bed")){ double hb=Math.min(.07,d*.1),m=h*.52;
      b(l,-X,X,0,h,-Z,-Z+hb); b(l,-X,X,.05,m*.55,-Z+hb,Z); b(l,-X+.02,X-.02,m*.55,m,-Z+hb,Z-.02);
      int n=w>1.2?2:1; double pw=(w-.12)/n; for(int i=0;i<n;i++) b(l,-X+.06+i*pw+.03,-X+.06+(i+1)*pw-.03,m,m+.1,-Z+hb+.04,-Z+hb+.42);
    } else if(k.startsWith("ward")){ int n=k.charAt(4)-'0'; b(l,-X,X,0,h,-Z,Z-.02); double p=w/n;
      for(int i=0;i<n;i++){ b(l,-X+i*p,-X+(i+1)*p,.07,h,Z-.02,Z); double hx=(i%2==0&&i<n-1)?-X+(i+1)*p-.05:-X+i*p+.05; b(l,hx-.01,hx+.01,h*.42,h*.56,Z,Z+.02);}
    } else if(k.equals("night")||k.equals("dresser")){ int c=k.equals("night")?1:2,r=k.equals("night")?2:3; double lg=Math.min(.08,h*.15); b(l,-X+.02,X-.02,0,lg,-Z+.03,Z-.04); b(l,-X,X,lg,h,-Z,Z-.018);
      double p=w/c,q=(h-lg-.03)/r; for(int i=0;i<c;i++)for(int j=0;j<r;j++) b(l,-X+i*p+.015,-X+(i+1)*p-.015,lg+j*q+.015,lg+(j+1)*q,Z-.018,Z);
    } else if(k.startsWith("sofa")){ boolean L=k.equals("sofaL"); int n=L?3:k.charAt(4)-'0'; double D=L?Math.min(.9,d):d,a=Math.min(.2,w*.16),bk=Math.min(.22,D*.27),s=h*.52,f=-Z+D;
      b(l,-X,X,.08,h*.34,-Z,f); b(l,-X+a,X-(L?0:a),h*.34,h,-Z,-Z+bk); b(l,-X,-X+a,h*.34,h*.72,-Z,f); if(!L) b(l,X-a,X,h*.34,h*.72,-Z,f);
      double p=(w-(L?a:2*a))/n; for(int i=0;i<n;i++){ double e=(L&&i==n-1)?Z:f; b(l,-X+a+i*p+.004,-X+a+(i+1)*p-.004,h*.34,s,-Z+bk,e); if(L&&i==n-1) b(l,-X+a+i*p,X,.08,h*.34,f,Z);}
    } else if(k.equals("coffee")||k.equals("table")){ double t=.035,g=Math.min(.055,w*.08); b(l,-X,X,h-t,h,-Z,Z);
      for(int i=-1;i<2;i+=2)for(int j=-1;j<2;j+=2) b(l,i*(X-.04-g/2)-g/2,i*(X-.04-g/2)+g/2,0,h-t,j*(Z-.04-g/2)-g/2,j*(Z-.04-g/2)+g/2);
      if(k.equals("coffee")) b(l,-X+.06,X-.06,h*.3,h*.3+.025,-Z+.06,Z-.06);
    } else if(k.equals("chair")){ double s=h*.5,g=.04; b(l,-X,X,s-.05,s,-Z,Z); b(l,-X,X,s+.08,h,-Z,-Z+.04);
      for(int i=-1;i<2;i+=2){ b(l,i*(X-g/2)-g/2,i*(X-g/2)+g/2,0,s-.05,Z-g,Z); b(l,i*(X-g/2)-g/2,i*(X-g/2)+g/2,0,s-.05,-Z,-Z+g); b(l,i*(X-g/2)-g/2,i*(X-g/2)+g/2,s,s+.08,-Z,-Z+g);}
    } else if(k.equals("tvst")){ double lg=Math.min(.08,h*.2),t=.025,p=w/3; b(l,-X+.05,X-.05,0,lg,-Z+.04,Z-.05); b(l,-X,X,h-t,h,-Z,Z); b(l,-X,X,lg,lg+t,-Z,Z); b(l,-X,X,lg+t,h-t,-Z,-Z+.015);
      b(l,-X,-X+p,lg+t,h-t,-Z+.015,Z); b(l,X-p,X,lg+t,h-t,-Z+.015,Z); b(l,-X+p,X-p,(h+lg)/2-.01,(h+lg)/2+.01,-Z+.015,Z-.01);
    } else if(k.equals("desk")){ double t=.03; b(l,-X,X,h-t,h,-Z,Z); b(l,-X,-X+t,0,h-t,-Z,Z-.02); double c=Math.min(.4,w*.35); b(l,X-c,X,.05,h-t,-Z,Z-.04);
      double q=(h-t-.06)/3; for(int i=0;i<3;i++) b(l,X-c+.01,X-.01,.06+i*q,.06+(i+1)*q-.012,Z-.04,Z-.02);
    } else if(k.equals("shelf")){ double t=.022; int n=Math.max(2,(int)Math.round(h/.36)); b(l,-X,-X+t,0,h,-Z,Z); b(l,X-t,X,0,h,-Z,Z); b(l,-X+t,X-t,0,h,-Z,-Z+.01);
      for(int i=0;i<=n;i++){ double y=i*(h-t)/n; b(l,-X+t,X-t,y,y+t,-Z+.01,Z);}
    } else if(k.equals("fridge")){ double s=h*.64; b(l,-X,X,0,h,-Z,Z-.05); b(l,-X,X,.04,s-.005,Z-.05,Z); b(l,-X,X,s+.005,h,Z-.05,Z); b(l,-X+.05,-X+.07,s-.5*Math.min(1,h/1.6),s-.06,Z,Z+.03); b(l,-X+.05,-X+.07,s+.06,Math.min(h-.05,s+.36),Z,Z+.03);
    } else if(k.equals("washer")){ b(l,-X,X,0,h,-Z,Z-.02); b(l,-X,X,h*.85,h,Z-.02,Z); b(l,-w*.3,w*.3,h*.22,h*.22+w*.6,Z-.02,Z); b(l,-w*.2,w*.2,h*.22+w*.1,h*.22+w*.5,Z,Z+.01);
    } else if(k.equals("cooker")){ b(l,-X,X,0,h-.02,-Z,Z-.03); b(l,-X,X,h*.86,h-.02,Z-.03,Z); b(l,-X+.01,X-.01,h*.18,h*.83,Z-.03,Z); b(l,-X+.08,X-.08,h*.76,h*.78,Z,Z+.03);
      for(int i=-1;i<2;i+=2)for(int j=-1;j<2;j+=2) b(l,i*w*.24-.08,i*w*.24+.08,h-.02,h,j*d*.22-.08,j*d*.22+.08);
    } else b(l,-X,X,0,h,-Z,Z);
    return l;
  }
  /** 9 floats... pos(3)+shade(1), 36 verts a box */
  static float[] faces(List<float[]> bs){
    float[] o=new float[bs.size()*36*4]; int n=0; int[][] q={{0,1,2,3},{5,4,7,6},{4,0,3,7},{1,5,6,2},{3,2,6,7},{4,5,1,0}}; float[] sh={.93f,.8f,.84f,.84f,1f,.7f};
    for(float[] b:bs){ float[][] v=corners(b); for(int f=0;f<6;f++) for(int i:new int[]{0,1,2,0,2,3}){ float[] p=v[q[f][i]]; o[n++]=p[0];o[n++]=p[1];o[n++]=p[2];o[n++]=sh[f]; } }
    return o; }
  static float[][] corners(float[] b){ return new float[][]{{b[0],b[1],b[5]},{b[3],b[1],b[5]},{b[3],b[4],b[5]},{b[0],b[4],b[5]},{b[0],b[1],b[2]},{b[3],b[1],b[2]},{b[3],b[4],b[2]},{b[0],b[4],b[2]}}; }
  static List<float[]> edges(List<float[]> bs){ int[] e={0,1,1,2,2,3,3,0,4,5,5,6,6,7,7,4,0,4,1,5,2,6,3,7}; List<float[]> l=new ArrayList<>();
    for(float[] b:bs){ float[][] v=corners(b); for(int i=0;i<24;i+=2){ float[] p=v[e[i]],r=v[e[i+1]]; l.add(new float[]{p[0],p[1],p[2],r[0],r[1],r[2]}); } } return l; }
}
