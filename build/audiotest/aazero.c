// aazero: AAudio streams of zeros (and a level-only microphone read). Never makes a sound, never stores audio.
#include <aaudio/AAudio.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <math.h>
static volatile long frames,calls; static volatile int err;
static aaudio_data_callback_result_t cb(AAudioStream*s,void*u,void*d,int32_t n){ memset(d,0,(size_t)n*AAudioStream_getChannelCount(s)*(AAudioStream_getFormat(s)==AAUDIO_FORMAT_PCM_FLOAT?4:2)); frames+=n; calls++; return AAUDIO_CALLBACK_RESULT_CONTINUE; }
static void ecb(AAudioStream*s,void*u,aaudio_result_t e){ err=e; }
static void out(int perf,int share,int rate,int fmt){
  AAudioStreamBuilder*b; AAudioStream*s=0; AAudio_createStreamBuilder(&b); frames=calls=0; err=0;
  AAudioStreamBuilder_setPerformanceMode(b,perf); AAudioStreamBuilder_setSharingMode(b,share); AAudioStreamBuilder_setSampleRate(b,rate); AAudioStreamBuilder_setFormat(b,fmt); AAudioStreamBuilder_setChannelCount(b,2);
  AAudioStreamBuilder_setUsage(b,AAUDIO_USAGE_GAME); AAudioStreamBuilder_setDataCallback(b,cb,0); AAudioStreamBuilder_setErrorCallback(b,ecb,0);
  aaudio_result_t r=AAudioStreamBuilder_openStream(b,&s); AAudioStreamBuilder_delete(b);
  printf("out perf %d share %d rate %d fmt %d: ",perf,share,rate,fmt); if(r){ printf("open failed %s\n",AAudio_convertResultToText(r)); return; }
  int32_t burst=AAudioStream_getFramesPerBurst(s); r=AAudioStream_requestStart(s); usleep(1500000); long f=frames; int64_t rd=AAudioStream_getFramesRead(s);
  printf("start %d got perf %d share %d burst %d cap %d frames %ld (want ~%d) read %lld xrun %d err %d -> %s\n",r,AAudioStream_getPerformanceMode(s),AAudioStream_getSharingMode(s),burst,AAudioStream_getBufferCapacityInFrames(s),f,rate*3/2,(long long)rd,AAudioStream_getXRunCount(s),err,(f>rate*9/8&&!err)?"RUNS":"STUCK");
  AAudioStream_requestStop(s); AAudioStream_close(s); }
static void in(int perf,int rate){
  AAudioStreamBuilder*b; AAudioStream*s=0; AAudio_createStreamBuilder(&b); AAudioStreamBuilder_setDirection(b,AAUDIO_DIRECTION_INPUT); AAudioStreamBuilder_setPerformanceMode(b,perf); AAudioStreamBuilder_setSampleRate(b,rate); AAudioStreamBuilder_setFormat(b,AAUDIO_FORMAT_PCM_I16); AAudioStreamBuilder_setChannelCount(b,1);
  aaudio_result_t r=AAudioStreamBuilder_openStream(b,&s); AAudioStreamBuilder_delete(b); printf("mic perf %d rate %d: ",perf,rate); if(r){ printf("open failed %s\n",AAudio_convertResultToText(r)); return; }
  AAudioStream_requestStart(s); static int16_t x[4800]; double e=0; long n=0,nz=0; for(int i=0;i<15*rate/4800;i++){ int k=AAudioStream_read(s,x,4800,300000000); if(k<=0) break; n+=k; if(i>1) for(int j=0;j<k;j++){ e+=(double)x[j]*x[j]; nz+=x[j]!=0; } if(n>=rate*3/2) break; }
  printf("frames %ld nonzero %ld%% level %.0f dBFS -> %s\n",n,n?nz*100/n:0,n?10*log10(e/n/1073741824.0+1e-12):0,(n>=rate&&nz)?"RUNS":"STUCK"); AAudioStream_requestStop(s); AAudioStream_close(s); }
int main(void){ setvbuf(stdout,0,_IONBF,0);
  out(10,1,48000,1); out(12,1,48000,2); out(12,0,48000,2); out(12,1,44100,1); out(11,1,48000,1);
  in(10,48000); in(12,48000); in(10,16000); return 0; }