import android.media.*; import java.nio.*; import java.util.*;
// Silent format matrix, offload/encoded support and hardware codec start test. Zeros only; nothing is stored.
public class ChkTest {
  static void track(int usage,int rate,int mask,int enc,int mode){ String n="usage "+usage+" rate "+rate+" ch "+Integer.bitCount(mask)+" enc "+enc+" mode "+mode; try{
    AudioFormat f=new AudioFormat.Builder().setSampleRate(rate).setChannelMask(mask).setEncoding(enc).build(); int bytes=enc==4?4:enc==2?2:enc==21?3:4; int fs=bytes*Integer.bitCount(mask);
    AudioTrack t=new AudioTrack.Builder().setAudioAttributes(new AudioAttributes.Builder().setUsage(usage).build()).setAudioFormat(f).setBufferSizeInBytes(Math.max(AudioTrack.getMinBufferSize(rate,mask,enc),rate/10*fs)).setPerformanceMode(mode).build();
    ByteBuffer z=ByteBuffer.allocateDirect(rate/50*fs); t.play(); long e=System.nanoTime()+1200000000L; while(System.nanoTime()<e){ z.clear(); t.write(z,z.capacity(),AudioTrack.WRITE_BLOCKING);} int h=t.getPlaybackHeadPosition(); int u=t.getUnderrunCount(); t.release();
    System.out.println((h>rate*3/4?"OK   ":"BAD  ")+n+" played "+h+"/"+(rate*6/5)+" underruns "+u); }catch(Throwable x){ System.out.println("BAD  "+n+" "+x); } }
  static void codec(MediaCodecInfo c,String mime){ String n=c.getName()+" "+mime; MediaCodec m=null; try{ m=MediaCodec.createByCodecName(c.getName()); MediaFormat f=MediaFormat.createVideoFormat(mime,1280,720);
    if(c.isEncoder()){ f.setInteger("bitrate",4000000); f.setInteger("frame-rate",30); f.setInteger("i-frame-interval",1); f.setInteger("color-format",MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible); }
    m.configure(f,null,null,c.isEncoder()?MediaCodec.CONFIGURE_FLAG_ENCODE:0); m.start(); int i=m.dequeueInputBuffer(1000000); m.stop(); System.out.println((i>=0?"OK   ":"BAD  ")+(c.isEncoder()?"enc ":"dec ")+n); }
    catch(Throwable x){ System.out.println("BAD  "+(c.isEncoder()?"enc ":"dec ")+n+" "+x.getClass().getSimpleName()+" "+x.getMessage()); } finally{ if(m!=null) m.release(); } }
  public static void main(String[] a){ if(a[0].equals("audio")){ int S=12,M=4,X=0xfc;
      track(1,44100,S,2,0); track(1,96000,S,4,0); track(1,192000,S,4,0); track(1,48000,S,21,0); track(1,48000,S,22,0); track(1,48000,M,2,0); track(1,48000,X,2,0); track(1,8000,M,2,0);
      track(14,48000,S,4,1); track(14,22050,S,2,0); track(5,48000,S,2,0); track(4,48000,S,2,0); track(2,48000,M,2,0); track(2,16000,M,2,0); track(6,48000,S,2,0); track(11,48000,S,2,0); track(12,48000,S,2,0); track(16,24000,M,2,0); track(1,48000,S,2,2);
      AudioAttributes at=new AudioAttributes.Builder().setUsage(1).setContentType(2).build(); int[] en={9,10,5,6,17,18,20}; String[] nm={"MP3","AAC_LC","AC3","E_AC3","AC4","E_AC3_JOC","OPUS"};
      for(int i=0;i<en.length;i++) System.out.println("INFO offload "+nm[i]+" "+AudioManager.getPlaybackOffloadSupport(new AudioFormat.Builder().setSampleRate(44100).setChannelMask(S).setEncoding(en[i]).build(),at));
    } else for(MediaCodecInfo c:new MediaCodecList(MediaCodecList.ALL_CODECS).getCodecInfos()){ if(c.isAlias()||!c.isHardwareAccelerated()) continue; for(String m:c.getSupportedTypes()) if(m.startsWith("video/")) { if(c.getName().contains("secure")) System.out.println("INFO "+c.getName()+" listed"); else codec(c,m);} }
    System.exit(0); } }