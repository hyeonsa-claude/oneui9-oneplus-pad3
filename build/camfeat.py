# Tab S9 camera sizes -> sizes the Pad 3 sensors really offer
import sys,re
s=open(sys.argv[1],encoding='utf8').read()
back={'4128x3096':'3264x2448','4128x2322':'3264x1836','3088x3088':'2464x2464','4128x2580':'1920x1200'}  # must exist both in the sensor list and in the app's resolution table
front={'4000x3000':'3264x2448','4000x2252':'3264x1836','2992x2992':'2448x2448','4000x2500':'1920x1200','2032x1524':'1920x1440','2032x1144':'1920x1080','1524x1524':'1200x1200','2032x1270':'1920x1200'}
both={'2896x1632':'1920x1080','1088x1088':'1080x1080'}
for m in (back,front,both):
    for a,b in m.items(): s=re.sub(r'\b%s\b'%a,b,s)
for k,v in {'FRONT_NORMAL_CAMERA_ID':'1','FRONT_CROP_FOV_CAMERA_ID':'1','SUPPORT_SENSOR_CROP':'false'}.items(): s,n=re.subn(r'(name="%s" value=")[^"]*'%k,r'\g<1>'+v,s); assert n==1,k
# rear photos use the full 13 MP sensor sizes (camsize.py adds them to the app's table); photos taken while recording stay smaller
for k,v in {'PICTURE_DEFAULT_RESOLUTION':'4160x3120','RESOLUTION_4BY3_LARGE':'4160x3120','RESOLUTION_16BY9_LARGE':'4160x2340','RESOLUTION_1BY1_LARGE':'3120x3120'}.items(): s,n=re.subn(r'(name="BACK_CAMERA_%s" value=")[^"]*'%k,r'\g<1>'+v,s); assert n==1,k
# recording sizes the sensors do not offer
for k in ('BACK_CAMCORDER_RESOLUTION_FEATURE_MAP_1440X1440','FRONT_CAMCORDER_RESOLUTION_FEATURE_MAP_1440X1440','FRONT_CAMCORDER_RESOLUTION_FEATURE_MAP_3840X2160'): s,n=re.subn(r'(name="%s" value=")[^"]*'%k,r'\g<1>false',s); assert n==1,k
open(sys.argv[2],'w',encoding='utf8',newline='\n').write(s); print(sorted(set(re.findall(r'\d{3,4}x\d{3,4}',s))))
