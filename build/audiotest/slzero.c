// slzero <case> [delay_ms] [run_ms]: play ONLY ZEROS through OpenSL ES the way a game engine does (44.1 kHz stereo buffer queue).
// case prime: enqueue, then play.  late: play, wait, then enqueue.  race: another thread enqueues while play is being started
#include <SLES/OpenSLES.h>
#include <SLES/OpenSLES_Android.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#define FR 1024
static const short zero[FR * 2];
static volatile int cb, enq, enqfail, maxgap;
static int delay_ms;
static SLAndroidSimpleBufferQueueItf q;
static long long t0, last;
static long long now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000LL + t.tv_nsec / 1000000; }
static void put(void) { if ((*q)->Enqueue(q, zero, sizeof zero) == SL_RESULT_SUCCESS) enq++; else enqfail++; }
static void done(SLAndroidSimpleBufferQueueItf b, void *c) {
    (void)b; (void)c;
    long long n = now(); if (last && n - last > maxgap) maxgap = (int)(n - last); last = n; cb++; put();
}
static void *feeder(void *a) { (void)a; usleep(delay_ms * 1000); printf("  enqueue at %lld ms\n", now() - t0); put(); put(); return 0; }
#define CK(x) do { SLresult r_ = (x); if (r_) { printf("FAIL %s = %u\n", #x, r_); return 1; } } while (0)
int main(int c, char **v) {
    const char *m = c > 1 ? v[1] : "prime"; delay_ms = c > 2 ? atoi(v[2]) : 0; int run = c > 3 ? atoi(v[3]) : 2500;
    setvbuf(stdout, 0, _IONBF, 0);
    SLObjectItf eo, mo, po; SLEngineItf e; SLPlayItf p; pthread_t th; int threaded = 0;
    CK(slCreateEngine(&eo, 0, 0, 0, 0, 0)); CK((*eo)->Realize(eo, SL_BOOLEAN_FALSE)); CK((*eo)->GetInterface(eo, SL_IID_ENGINE, &e));
    CK((*e)->CreateOutputMix(e, &mo, 0, 0, 0)); CK((*mo)->Realize(mo, SL_BOOLEAN_FALSE));
    SLDataLocator_AndroidSimpleBufferQueue lb = {SL_DATALOCATOR_ANDROIDSIMPLEBUFFERQUEUE, 2};
    SLDataFormat_PCM f = {SL_DATAFORMAT_PCM, 2, SL_SAMPLINGRATE_44_1, 16, 16, SL_SPEAKER_FRONT_LEFT | SL_SPEAKER_FRONT_RIGHT, SL_BYTEORDER_LITTLEENDIAN};
    SLDataSource s = {&lb, &f}; SLDataLocator_OutputMix lm = {SL_DATALOCATOR_OUTPUTMIX, mo}; SLDataSink k = {&lm, 0};
    const SLInterfaceID id[] = {SL_IID_ANDROIDSIMPLEBUFFERQUEUE}; const SLboolean rq[] = {SL_BOOLEAN_TRUE};
    CK((*e)->CreateAudioPlayer(e, &po, &s, &k, 1, id, rq)); CK((*po)->Realize(po, SL_BOOLEAN_FALSE));
    CK((*po)->GetInterface(po, SL_IID_PLAY, &p)); CK((*po)->GetInterface(po, SL_IID_ANDROIDSIMPLEBUFFERQUEUE, &q)); CK((*q)->RegisterCallback(q, done, 0));
    t0 = now();
    if (!strcmp(m, "prime")) { put(); put(); }
    if (!strcmp(m, "race")) { threaded = 1; pthread_create(&th, 0, feeder, 0); }
    CK((*p)->SetPlayState(p, SL_PLAYSTATE_PLAYING)); printf("  play returned at %lld ms\n", now() - t0);
    if (!strcmp(m, "late")) feeder(0);
    usleep(run * 1000);
    SLAndroidSimpleBufferQueueState st; (*q)->GetState(q, &st);
    printf("%s delay %d: callbacks %d (want about %d) enqueued %d failed %d queued %u longest gap %d ms -> %s\n", m, delay_ms, cb, run * 441 / 10 / FR, enq, enqfail, st.count, maxgap, cb > run * 441 / 10 / FR / 4 ? "RUNS" : "STUCK");
    if (threaded) pthread_join(th, 0);
    (*p)->SetPlayState(p, SL_PLAYSTATE_STOPPED); (*po)->Destroy(po); (*mo)->Destroy(mo); (*eo)->Destroy(eo); return 0;
}
