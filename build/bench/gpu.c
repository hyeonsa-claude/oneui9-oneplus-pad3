/* offscreen GLES3 fragment load at 3392x2400; linked against the device's own bionic, no NDK needed */
typedef unsigned int u; typedef void*P; typedef struct{long s,n;}ts;
int printf(const char*,...);int fflush(P);void exit(int);int clock_gettime(int,ts*);
P eglGetDisplay(P);u eglInitialize(P,int*,int*);u eglChooseConfig(P,const int*,P*,int,int*);P eglCreateContext(P,P,P,const int*);P eglCreatePbufferSurface(P,P,const int*);u eglMakeCurrent(P,P,P,P);u eglBindAPI(u);
u glCreateShader(u);void glShaderSource(u,int,const char*const*,const int*);void glCompileShader(u);void glGetShaderiv(u,u,int*);u glCreateProgram(void);void glAttachShader(u,u);void glLinkProgram(u);void glUseProgram(u);int glGetUniformLocation(u,const char*);void glUniform1f(int,float);
void glGenTextures(int,u*);void glBindTexture(u,u);void glTexStorage2D(u,int,u,int,int);void glGenFramebuffers(int,u*);void glBindFramebuffer(u,u);void glFramebufferTexture2D(u,u,u,u,int);u glCheckFramebufferStatus(u);void glViewport(int,int,int,int);void glDrawArrays(u,int,int);void glFinish(void);const char*glGetString(u);
static double now(){ts t;clock_gettime(1,&t);return t.s+t.n*1e-9;}
static u sh(u k,const char*s){u o=glCreateShader(k);int r;glShaderSource(o,1,&s,0);glCompileShader(o);glGetShaderiv(o,0x8B81,&r);if(!r){printf("shader failed\n");exit(1);}return o;}
int main(int c,char**v,char**e){
  int n,ca[]={0x3040,0x40,0x3033,1,0x3024,8,0x3038},xa[]={0x3098,3,0x3038},pa[]={0x3057,16,0x3056,16,0x3038};P d=eglGetDisplay(0),cfg;eglInitialize(d,0,0);eglBindAPI(0x30A0);eglChooseConfig(d,ca,&cfg,1,&n);P x=eglCreateContext(d,cfg,0,xa),s=eglCreatePbufferSurface(d,cfg,pa);if(!eglMakeCurrent(d,s,s,x)){printf("egl failed\n");return 1;}
  printf("%s | %s\n",glGetString(0x1F01),glGetString(0x1F02));
  u p=glCreateProgram();glAttachShader(p,sh(0x8B31,"#version 300 es\nvoid main(){vec2 q=vec2((gl_VertexID<<1)&2,gl_VertexID&2);gl_Position=vec4(q*2.-1.,0,1);}"));
  glAttachShader(p,sh(0x8B30,"#version 300 es\nprecision highp float;uniform float t;out vec4 o;void main(){vec2 z=gl_FragCoord.xy/900.-1.3,k=vec2(sin(t),cos(t))*.7;float a=0.;for(int i=0;i<60;i++){z=vec2(z.x*z.x-z.y*z.y,2.*z.x*z.y)+k;z=clamp(z,-4.,4.);a+=exp(-dot(z,z))*sin(z.x);}o=vec4(a,z,1);}"));glLinkProgram(p);glUseProgram(p);int l=glGetUniformLocation(p,"t");
  u t,f;glGenTextures(1,&t);glBindTexture(0xDE1,t);glTexStorage2D(0xDE1,1,0x8058,3392,2400);glGenFramebuffers(1,&f);glBindFramebuffer(0x8D40,f);glFramebufferTexture2D(0x8D40,0x8CE0,0xDE1,t,0);if(glCheckFramebufferStatus(0x8D40)!=0x8CD5){printf("fbo failed\n");return 1;}glViewport(0,0,3392,2400);
  for(int r=0;r<4;r++){double a=now(),b;int k=0;do{for(int i=0;i<4;i++,k++){glUniform1f(l,k*.01f);glDrawArrays(4,0,3);}glFinish();b=now();}while(b-a<3);printf("gpu %d s: %.1f frames/s\n",(r+1)*3,k/(b-a));fflush(0);}
  return 0;}
void __libc_init(void*,void(*)(void),int(*)(int,char**,char**),void*);struct st{void*a,*b,*c;};static struct st S;
__attribute__((used)) void cstart(void*raw){static void*none[1];S.a=none+1-1;__libc_init(raw,0,main,&S);}
__asm__(".globl _start\n_start: mov x0,sp\n b cstart\n");
