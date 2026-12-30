typedef unsigned long z; void*malloc(z);void free(void*);int printf(const char*,...);void exit(int);int fflush(void*);
void go(void){ int dirty=0,n=0; z sz[]={24,40,120,144,200,512,1500,4000,20000};
 for(int s=0;s<9;s++){ void*p[64];
  for(int i=0;i<64;i++){p[i]=malloc(sz[s]);for(z k=0;k<sz[s];k++)((volatile unsigned char*)p[i])[k]=0xAA;}
  for(int i=0;i<64;i++)free(p[i]);
  for(int i=0;i<64;i++){volatile unsigned char*q=malloc(sz[s]);n++;for(z k=0;k<sz[s];k++)if(q[k]){dirty++;break;}} }
 printf("reused blocks %d, dirty %d\n",n,dirty); fflush(0); exit(0);}
__asm__(".globl _start\n_start:\n mov x29,#0\n mov x30,#0\n bl go\n");
