# OnePlus audio module config -> version that is safe with Samsung's audioserver:
#  - no spatializer output (deadlocks audioserver)
#  - deep_buffer_out offers only 8.24 PCM, as in Samsung's own vendor config: audioserver always writes 8.24 there, whatever format is negotiated.
#    Any other format there plays as full-scale noise at any volume (measured in the shared buffer). All other outputs: 16 bit, no packed 24 bit
import sys,re
import xml.dom.minidom as m
s=open(sys.argv[1],encoding='utf8').read(); s=re.sub(r'<!--.*?-->','',s,flags=re.S)
s=re.sub(r'[ \t]*<mixPort name="spatializer".*?</mixPort>\n?','',s,flags=re.S); s=re.sub(r',spatializer(?=[",])|(?<=")spatializer,','',s)
# UNCHECKED outputs (hi-res direct, compressed, mmap) could hit the same format mismatch: drop them so sound falls back to the verified mixer outputs
for n in ('direct_pcm_out','compress_offload_out','mmap_no_irq_out'):
    s,c=re.subn(r'[ \t]*<mixPort name="'+n+r'".*?</mixPort>\n?','',s,flags=re.S); assert c==1,(n,c)
    s=re.sub(r'(sources="[^"]*")',lambda m:'sources="'+','.join(v for v in m.group(1)[9:-1].split(',') if v.strip()!=n)+'"',s)
    assert n not in s,n
s=re.sub(r'[ \t]*<route [^>]*sources=""[^>]*/>\n?','',s)
def port(x):
    t=x.group(0)
    if 'name="deep_buffer_out"' in t[:80]: return t.replace('INT_24_BIT','FIXED_Q_8_24')
    if 'role="source"' not in t[:200] or 'INT_24_BIT' not in t: return t
    if 'INT_16_BIT' in t: return re.sub(r'[ \t]*<profile[^>]*INT_24_BIT[^>]*/>\n?','',t)
    return t.replace('INT_24_BIT','INT_16_BIT')
# Bluetooth ports: Samsung connects them with no encoded format and its own config lists none (only for broadcast).
# With a list present the policy refuses the device ("could not find HW module") and sound stays on the speaker.
def bt(x):
    t=x.group(0); return t if 'connection="bt-' not in t or 'OUT_BROADCAST' in t else re.sub(r' encodings="[^"]*"','',t)
s=re.sub(r'<devicePort [^>]*>',bt,s); assert [re.search('tagName="([^"]+)',d).group(1) for d in re.findall(r'<devicePort [^>]*connection="bt-[^>]*>',s) if 'encodings=' in d]==['bt_ble_broadcast']
s=re.sub(r'<mixPort .*?</mixPort>',port,s,flags=re.S); s=re.sub(r'\n\s*\n+','\n',s)
m.parseString(s.encode()); assert 'spatializer' not in s
for p in re.findall(r'<mixPort .*?</mixPort>',s,flags=re.S):
    if 'role="source"' in p: assert 'INT_24_BIT' not in p; print(re.search('name="([^"]+)',p).group(1),sorted(set(re.findall('pcmType="([^"]+)',p))))
d=re.search(r'name="deep_buffer_out".*?</mixPort>',s,flags=re.S).group(0); assert re.findall('pcmType="([^"]+)',d)==['FIXED_Q_8_24'],d
print('24-bit left (inputs/devices):',re.findall(r'<[^>]*INT_24_BIT[^>]*>',s)[:6]); open(sys.argv[2],'w',encoding='utf8',newline='\n').write(s)
