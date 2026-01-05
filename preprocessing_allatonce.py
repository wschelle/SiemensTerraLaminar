#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Wed Feb  8 13:44:35 2023

@author: WauWter
"""

import numpy as np
import nibabel as nib
from scipy.signal import savgol_filter
from tqdm import tqdm
import os
os.chdir('/home/control/wousch/')
from Python.python_scripts.wauwterfmri import *

sub='sub-026'
rdir='/home/control/wousch/project/bids/'+sub+'/'

tasks=['task-wmg_run-1','task-wmg_run-2','task-wmg_run-3','task-loc_run-1']
ntask=len(tasks)
filenames=[rdir+'derivatives/pipe/func/'+sub+'_'+tasks[x] for x in range(ntask)]


mgh=nib.load(filenames[0]+'_lh.mgz')
img1=mgh.get_fdata()
img1=np.squeeze(img1)
mgh=nib.load(filenames[0]+'_rh.mgz')
img2=mgh.get_fdata()
img2=np.squeeze(img2)
img1size=img1.shape
img2size=img2.shape
nvl=img1size[0]
nvr=img2size[0]
sm1=np.concatenate([img1,img2])
del img1,img2
smsize=sm1.shape
nv=smsize[0]
nt1=smsize[1]
mask1=np.zeros([nv],dtype=np.int16)
mask1[np.mean(sm1,axis=1)>50]=1

mgh=nib.load(filenames[1]+'_lh.mgz')
img1=mgh.get_fdata()
img1=np.squeeze(img1)
mgh=nib.load(filenames[1]+'_rh.mgz')
img2=mgh.get_fdata()
img2=np.squeeze(img2)
sm2=np.concatenate([img1,img2])
del img1,img2
nt2=sm2.shape[1]
mask2=np.zeros([nv],dtype=np.int16)
mask2[np.mean(sm2,axis=1)>50]=1

mgh=nib.load(filenames[2]+'_lh.mgz')
img1=mgh.get_fdata()
img1=np.squeeze(img1)
mgh=nib.load(filenames[2]+'_rh.mgz')
img2=mgh.get_fdata()
img2=np.squeeze(img2)
sm3=np.concatenate([img1,img2])
del img1,img2
nt3=sm3.shape[1]
mask3=np.zeros([nv],dtype=np.int16)
mask3[np.mean(sm3,axis=1)>50]=1

mgh=nib.load(filenames[3]+'_lh.mgz')
img1=mgh.get_fdata()
img1=np.squeeze(img1)
mgh=nib.load(filenames[3]+'_rh.mgz')
img2=mgh.get_fdata()
img2=np.squeeze(img2)
sm4=np.concatenate([img1,img2])
del img1,img2
nt4=sm4.shape[1]
mask4=np.zeros([nv],dtype=np.int16)
mask4[np.mean(sm4,axis=1)>50]=1

sm=np.concatenate([sm1,sm2],axis=1)
sm=np.concatenate([sm,sm3],axis=1)
sm=np.concatenate([sm,sm4],axis=1)
del sm1,sm2,sm3,sm4

tr=1.
cut=0.01

mp5=np.zeros([3,sm.shape[1]],dtype=np.float32)
mp5[0,0:nt1]=1
mp5[1,nt1:nt1+nt2]=1
mp5[2,nt1+nt2:nt1+nt2+nt3]=1

mp1=loadmp(filenames[0]+'_mp')
mp2=loadmp(filenames[1]+'_mp')
mp3=loadmp(filenames[2]+'_mp')
mp4=loadmp(filenames[3]+'_mp')
mp=np.concatenate([mp1,mp2],axis=1)
mp=np.concatenate([mp,mp3],axis=1)
mp=np.concatenate([mp,mp4],axis=1)

mp=hpfilt(mp,tr,cut,mp5,0,0)

mp1b=loadmp(filenames[0]+'_mp-maxdisp_delt')
mp2b=loadmp(filenames[1]+'_mp-maxdisp_delt')
mp3b=loadmp(filenames[2]+'_mp-maxdisp_delt')
mp4b=loadmp(filenames[3]+'_mp-maxdisp_delt')
mpb=np.concatenate([mp1b,mp2b,mp3b,mp4b])
mp=np.vstack([mp,mpb])
mp=np.concatenate([mp,mp5],axis=0)
dispmat(mp)

mask=mask1*mask2*mask3*mask4
print(np.sum(mask1),np.sum(mask2),np.sum(mask3),np.sum(mask4),np.sum(mask))

sm2=hpfilt(sm,tr,cut,mp,mask,1)

sm3=np.zeros([nv,sm.shape[1]],dtype=np.float32)
for i in tqdm(range(nv)):
    if mask[i] != 0:
            sm3[i,:]=savgol_filter(sm2[i,:],12,4,mode='mirror')

write_mgh(filenames[0]+'_SavGol_lh.mgz',sm3[0:nvl,0:nt1])
write_mgh(filenames[0]+'_SavGol_rh.mgz',sm3[nvl:,0:nt1])
write_mgh(filenames[1]+'_SavGol_lh.mgz',sm3[0:nvl,nt1:nt1+nt2])
write_mgh(filenames[1]+'_SavGol_rh.mgz',sm3[nvl:,nt1:nt1+nt2])
write_mgh(filenames[2]+'_SavGol_lh.mgz',sm3[0:nvl,nt1+nt2:nt1+nt2+nt3])
write_mgh(filenames[2]+'_SavGol_rh.mgz',sm3[nvl:,nt1+nt2:nt1+nt2+nt3])
write_mgh(filenames[3]+'_SavGol_lh.mgz',sm3[0:nvl,nt1+nt2+nt3:])
write_mgh(filenames[3]+'_SavGol_rh.mgz',sm3[nvl:,nt1+nt2+nt3:])
