#define _GNU_SOURCE
#include <pthread.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <fcntl.h>
#include <unistd.h>
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
static double secs=4;
static void* work(void*a){ /* mixed integer, float and cache work; returns iterations */
  int core=(int)(intptr_t)a; if(core>=0){cpu_set_t s;CPU_ZERO(&s);CPU_SET(core,&s);sched_setaffinity(0,sizeof s,&s);}
  uint32_t *m=malloc(1<<20); for(int i=0;i<1<<18;i++)m[i]=i*2654435761u; double f=1.1; uint64_t x=88172645463325252ull; long n=0; double e=now()+secs;
  while(now()<e){for(int i=0;i<20000;i++){x^=x<<13;x^=x>>7;x^=x<<17;uint32_t k=x&((1<<18)-1);m[k]+=(uint32_t)x;f=f*1.0000001+m[(k*7)&((1<<18)-1)]*1e-12;if(f>1e6)f=1.1;}n++;}
  double*r=malloc(16);r[0]=n/secs;r[1]=f+m[5];return r;}
static double run(int threads,int core){pthread_t t[8];double s=0;for(int i=0;i<threads;i++)pthread_create(t+i,0,work,(void*)(intptr_t)core);for(int i=0;i<threads;i++){double*r;pthread_join(t[i],(void**)&r);s+=r[0];}return s;}
int main(int c,char**v){
  printf("cpu single (free)   %.0f\n",run(1,-1));fflush(stdout); secs=2;
  printf("cpu core0 %.0f  core7 %.0f\n",run(1,0),run(1,7));fflush(stdout); secs=8;
  double a=run(8,-1);printf("cpu 8 threads 8 s   %.0f\n",a);fflush(stdout);
  size_t z=256<<20;char*p=malloc(z),*q=malloc(z);memset(p,1,z);memset(q,2,z);double t=now();for(int i=0;i<12;i++)memcpy(i&1?p:q,i&1?q:p,z);printf("memcpy %.1f GB/s\n",12.0*z/1e9/(now()-t));
  const char*f="/data/local/tmp/bench.tmp";int d=open(f,O_CREAT|O_TRUNC|O_RDWR|O_DIRECT,0600);if(d>=0){char*b;posix_memalign((void**)&b,4096,1<<20);memset(b,7,1<<20);t=now();for(int i=0;i<512;i++)if(write(d,b,1<<20)<0)break;fsync(d);double w=now()-t;lseek(d,0,0);t=now();for(int i=0;i<512;i++)if(read(d,b,1<<20)<0)break;printf("storage write %.0f MB/s read %.0f MB/s\n",512/w,512/(now()-t));close(d);unlink(f);}
  return 0;}
