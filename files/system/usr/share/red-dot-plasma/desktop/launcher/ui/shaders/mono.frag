#version 440
layout(location=0) in vec2 uv; layout(location=1) in vec4 box; layout(location=2) in vec4 glyph;
layout(location=3) in vec4 c0; layout(location=4) in vec4 c1; layout(location=5) in vec4 info;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float px; };
layout(binding=1) uniform sampler2D source;
float depth(vec2 p){ vec2 h=(box.zw-box.xy)*0.5; float rr=info.y*h.x*2.0; vec2 q=abs(p-(box.xy+box.zw)*0.5)-h+rr;
  return (rr-length(max(q,0.0))-min(max(q.x,q.y),0.0))/(h.x*2.0); }
float ink(vec2 p){
  if(p.x<0.0||p.y<0.0||p.x>1.0||p.y>1.0) return 0.0;
  vec4 t=texture(source,p); vec3 c=t.rgb/max(t.a,0.001);
  if(info.x>0.5){ float y=clamp(((p.y-box.y)/(box.w-box.y)-0.2)/0.6,0.0,1.0); vec3 d=c-mix(c0.rgb,c1.rgb,y);
    float m=sqrt(dot(d*d,vec3(0.3,0.5,0.2)));
    return pow(clamp((m-info.w*0.2)/(info.w*0.65),0.0,1.0),0.8)*smoothstep(0.1,0.115,depth(p))*t.a; }
  float g=dot(c,vec3(0.3,0.59,0.11));
  return t.a*(info.w-info.z<0.12?1.0:0.3+0.7*clamp((g-info.z)/(info.w-info.z),0.0,1.0));
}
void main(){
  vec2 d=uv-0.5; float rad=length(d)*px, R=0.455*px, disc=clamp(R-rad+0.5,0.0,1.0), v=0.0, o=0.25/px;
  if(glyph.w>0.5) v=0.25*(ink(glyph.xy+(d+vec2(-o,-o))*glyph.z)+ink(glyph.xy+(d+vec2(o,-o))*glyph.z)
                         +ink(glyph.xy+(d+vec2(-o,o))*glyph.z)+ink(glyph.xy+(d+vec2(o,o))*glyph.z));
  float rim=max(0.0,1.0-abs(rad-R+0.5))*0.14;
  vec3 c=mix(mix(vec3(0.106,0.106,0.118),vec3(1.0),rim),vec3(1.0),v);
  fragColor=vec4(c,1.0)*disc*qt_Opacity;
}
