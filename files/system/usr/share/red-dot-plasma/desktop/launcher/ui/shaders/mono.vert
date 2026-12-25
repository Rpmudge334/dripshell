#version 440
// Studies the icon once per corner: where it is, its background colour and where its glyph sits.
layout(location=0) in vec4 qt_Vertex; layout(location=1) in vec2 qt_MultiTexCoord0;
layout(location=0) out vec2 uv; layout(location=1) out vec4 box; layout(location=2) out vec4 glyph;
layout(location=3) out vec4 c0; layout(location=4) out vec4 c1; layout(location=5) out vec4 info;
layout(std140,binding=0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float px; };
layout(binding=1) uniform sampler2D source;
const int G=40;
vec4 tex(vec2 p){ vec4 t=textureLod(source,p,0.0); return vec4(t.rgb/max(t.a,0.001),t.a); }
float dist(vec3 a,vec3 b){ vec3 d=a-b; return sqrt(dot(d*d,vec3(0.3,0.5,0.2))); }
float luma(vec3 c){ return dot(c,vec3(0.3,0.59,0.11)); }
float depth(vec2 p,vec4 b,float r){ vec2 h=(b.zw-b.xy)*0.5; float rr=r*h.x*2.0; vec2 q=abs(p-(b.xy+b.zw)*0.5)-h+rr;
  return (rr-length(max(q,0.0))-min(max(q.x,q.y),0.0))/(h.x*2.0); }
void main(){
  uv=qt_MultiTexCoord0; gl_Position=qt_Matrix*qt_Vertex;
  vec2 lo=vec2(1.0),hi=vec2(0.0); float n=0.0; float cell=1.0/float(G);
  for(int j=0;j<G;++j) for(int i=0;i<G;++i){ vec2 p=(vec2(i,j)+0.5)*cell; if(tex(p).a>0.6){ n+=1.0; lo=min(lo,p-cell*0.5); hi=max(hi,p+cell*0.5); } }
  if(n<8.0){ lo=vec2(0.0); hi=vec2(1.0); }
  box=vec4(lo,hi); vec2 w=hi-lo;
  float wide=0.0; for(int i=0;i<24;++i) if(tex(vec2(lo.x+w.x*(float(i)+0.5)/24.0,lo.y+w.y*0.06)).a>0.6) wide+=1.0;
  float r=wide<14.5?0.5:0.24;
  bool plate=n*cell*cell/(w.x*w.y)>0.74 && w.x/w.y>0.85 && w.x/w.y<1.18;
  // Background: the ring sample closest to all others, at the top and at the bottom
  vec3 best[2]; 
  for(int s=0;s<2;++s){ vec3 v[14];
    for(int k=0;k<14;++k){ vec2 q; float t=(float(k)+0.5)/14.0;
      if(r>0.4){ float a=mix(0.45,2.69,t); q=vec2(0.5)+0.375*vec2(cos(a),-sin(a)); }
      else if(k<8) q=vec2(mix(0.24,0.76,float(k)/7.0),0.125);
      else q=vec2(k<11?0.125:0.875,0.2+0.05*float(k<11?k-8:k-11));
      if(s==1) q.y=1.0-q.y;
      v[k]=tex(lo+w*q).rgb; }
    float bd=1e9; best[s]=v[0];
    for(int a=0;a<14;++a){ float d=0.0; for(int b=0;b<14;++b) d+=dist(v[a],v[b]); if(d<bd){ bd=d; best[s]=v[a]; } } }
  if(dist(best[0],best[1])>0.235) plate=false;
  c0=vec4(best[0],0.0); c1=vec4(best[1],0.0);
  float h[32]; float l[32]; for(int k=0;k<32;++k){ h[k]=0.0; l[k]=0.0; }
  float inside=0.0,vals=0.0;
  for(int j=0;j<G;++j) for(int i=0;i<G;++i){ vec2 p=lo+w*(vec2(i,j)+0.5)*cell; vec4 t=tex(p);
    if(t.a>0.6) l[int(clamp(luma(t.rgb)*31.99,0.0,31.0))]+=1.0;
    if(t.a>0.9 && depth(p,box,r)>0.105){ inside+=1.0; float y=clamp(((p.y-lo.y)/w.y-0.2)/0.6,0.0,1.0);
      float d=dist(t.rgb,mix(best[0],best[1],y)); if(d>0.1){ vals+=1.0; h[int(clamp(d*31.99,0.0,31.0))]+=1.0; } } }
  if(vals<inside*0.015||vals>inside*0.85) plate=false;
  float a=0.0,b=0.0;                        // plate: top contrast; otherwise: darkest and lightest tone
  if(plate){ float s=0.0; b=1.0; for(int k=0;k<32;++k){ s+=h[k]; if(s>=vals*0.8){ b=max(0.12,(float(k)+0.5)/32.0); break; } } }
  else { float tot=0.0,s=0.0; for(int k=0;k<32;++k) tot+=l[k]; bool f=false; b=1.0;
    for(int k=0;k<32;++k){ s+=l[k]; if(!f&&s>=tot*0.05){ a=float(k)/32.0; f=true; } if(s>=tot*0.95){ b=float(k+1)/32.0; break; } } }
  info=vec4(plate?1.0:0.0,r,a,b);
  vec2 g0=vec2(1.0),g1=vec2(0.0);
  if(plate){ for(int j=0;j<G;++j) for(int i=0;i<G;++i){ vec2 p=lo+w*(vec2(i,j)+0.5)*cell; vec4 t=tex(p);
      if(t.a>0.9&&depth(p,box,r)>0.105){ float y=clamp(((p.y-lo.y)/w.y-0.2)/0.6,0.0,1.0);
        if(dist(t.rgb,mix(best[0],best[1],y))>b*0.4){ g0=min(g0,p-w*cell*0.5); g1=max(g1,p+w*cell*0.5); } } } }
  if(g1.x<=g0.x){ g0=lo; g1=hi; }
  vec2 s=g1-g0; glyph=vec4((g0+g1)*0.5,max(max(max(s.x,s.y)/0.52,length(s)/0.67),0.6),n<8.0?0.0:1.0);
}
