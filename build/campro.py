# campro.py <smali dir> : pro mode ISO and white balance, hyperlapse speed and stop, panorama start (see Pad3Cam.java)
import re,sys
D=sys.argv[1]; C='com/samsung/android/camera/core2'; P='Lcom/samsung/android/camera/core2/Pad3Cam;'
def edit(f,a,b,n=1):
    p=f'{D}/{f}'; s=open(p,encoding='utf8').read(); s,k=re.subn(a,b,s,flags=re.S); assert k==n,(f,k); open(p,'w',encoding='utf8',newline='\n').write(s)
# 1. every request value goes through SemCaptureRequest.d
edit(f'{C}/local/vendorkey/SemCaptureRequest.smali', r'(    :try_start_12\n(?:\s*\.line \d+\n|\s*\n)*    invoke-virtual \{p0, p2, p3\}, Landroid/hardware/camera2/CaptureRequest\$Builder;->set\()',
 lambda m:f'''    invoke-static {{p0, p2, p3}}, {P}->set(Landroid/hardware/camera2/CaptureRequest$Builder;Landroid/hardware/camera2/CaptureRequest$Key;Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :pad3_send

    return-void

    :pad3_send
'''+m.group(1))
# 2. panorama: horizontal view angle of the rear camera (4.6592 mm wide sensor, 3.39 mm lens = 69 degrees); only Samsung's driver reports it
edit(f'{C}/CamCapability.smali', r'(\.method public final B\(F\)F\n.*?LensCapability;->e:\[F\n(?:(?!\.end method).)*?if-nez p0, :cond_34\n(?:\s*\.line \d+\n|\s*\n)*)    return v2', r'\1    const/high16 v2, 0x428a0000    # 69.0f\n\n    return v2')
# 3. hyperlapse: do not wait 10 s for Samsung's driver to confirm the stop
edit('jd/d.smali', r'(sget-object v1, Lx8/k1;->SET_HYPERLAPSE_RECORDING_STOP_TRIGGER:Lx8/k1;\s+(?:\.line \d+\s+)*check-cast v2, Ln8/e0;\s+(?:\.line \d+\s+)*)invoke-virtual \{v2, v1\}, Ln8/e0;->a\(Lx8/k1;\)V\n', r'\1nop\n')
# 4. hyperlapse speed
edit('b9/u.smali', r'(MediaRecorder;->setCaptureRate\(D\)V\n(?:\s*\.line \d+\n|\s*\n)*(?:    :[a-z]+_141\n)+)', lambda m:m.group(1)+f'''    iget-object v0, p0, Lb9/u;->n:Lb9/j;

    iget v3, v0, Lb9/j;->m:I

    iget v0, v0, Lb9/j;->g:I

    invoke-static {{v10, v3, v0}}, {P}->rate(Landroid/media/MediaRecorder;II)V

''')
edit('y8/i.smali', r'(\.method public final W\(I\)V\n    \.registers 4\n)', lambda m:m.group(1)+f'''
    invoke-static {{p1}}, {P}->speed(I)Z

    move-result v0

    if-eqz v0, :pad3_same

    invoke-virtual {{p0}}, Ly8/i;->R()V

    :pad3_same
''')
# 4b. touching the preview to focus: the metering mode exists only in Samsung's driver, so there is none to look up
edit('n8/h.smali', r'(getPublicSetting\(Landroid/hardware/camera2/CaptureRequest\$Key;\)Ljava/lang/Object;\s+(?:\.line \d+\s+)*move-result-object p1\s+(?:\.line \d+\s+)*check-cast p1, Ljava/lang/Integer;\n)(\s*(?:\.line \d+\s+)*invoke-virtual \{p1\}, Ljava/lang/Integer;->intValue\(\)I\s+(?:\.line \d+\s+)*move-result p1\n)',
 r'''\1
    if-nez p1, :pad3_mode

    const/4 p1, 0x0

    goto :pad3_none

    :pad3_mode
\2
    :pad3_none
''')
# 4c. filters: the frame rates for effects are listed only by Samsung's driver, and several places expect the list; take them from the standard list
S=f'L{C}/CamCapability$CameraCharacteristicsSupplier;'
edit(f'{C}/CamCapability.smali', r'(\.method public final h\(\)Ljava/util/List;\n(?:(?!\.end method).)*?)    sget-object v0, Ljava/util/Collections;->EMPTY_LIST:Ljava/util/List;\n', lambda m:m.group(1)+f'''    iget-object v0, p0, L{C}/local/capability/ControlCapability;->a:{S}

    invoke-interface {{v0}}, {S}->a()Landroid/hardware/camera2/CameraCharacteristics;

    move-result-object v0

    invoke-static {{v0}}, {P}->rates(Landroid/hardware/camera2/CameraCharacteristics;)Ljava/util/List;

    move-result-object v0
''')
# 5. ISO by hand: every camera request is finished by Pad3Cam, every preview result is shown to it
import glob
n=0
for f in glob.glob(f'{D}/{C}/device/*.smali'):
    t=open(f,encoding='utf8').read(); u,k=re.subn(r'invoke-virtual \{(\w+)\}, Landroid/hardware/camera2/CaptureRequest\$Builder;->build\(\)', lambda m:f'invoke-static {{{m.group(1)}}}, {P}->build(Landroid/hardware/camera2/CaptureRequest$Builder;)',t); n+=k
    if k: open(f,'w',encoding='utf8',newline='\n').write(u)
assert n in (0,8),n     # 0: already done in this tree
f=f'{C}/device/CamDevicePrevCaptureCallback.smali'
if n: edit(f, r'(\.method public final onCaptureCompleted\([^\n]*\n    \.registers 6\n)', lambda m:m.group(1)+f'''
    invoke-static {{p3}}, {P}->frame(Landroid/hardware/camera2/CaptureResult;)V
''')
print('pro mode, panorama, hyperlapse connected')
