#!/bin/bash

##########################################
##					##
##	Welcome 7T warrior!		##
##   This script does the following:	##
##					##
## - remove useless prescans		##
## - convert dicom 2 nii + BIDS		##
## - MP2RAGE correction			##
## - POCS correction			##
## - NORDIC denoising			##
##                                      ##
##   Follow the 5 easy steps below	##
##					##
##########################################

## Run like so:
# qsub -l 'walltime=24:00:00,mem=128gb' prepraw7T.sh ## Torque cluster
# sbatch --mem=128G --time=24:00:00 prepraw7T.sh ## Slurm cluster

## STEP 1: Fill out/check subject specs here
sub='sub-001' # subjid
rdir='/project/3017081.01/' # project root folder
rawdir=$rdir'raw/7T/' # raw data folder
bidsdir=$rdir'bids7T/' # BIDS folder
homedir=$rdir'required/' # This folder contains necessary matlab/python/shell scripts for preprocessing. Make sure you have it!
matlabfolder=$homedir'Documents/MATLAB/'
datadir=$rawdir$sub'/'
reference_subject='sub-018' # This is a reference subject. All additional scripts will be copied from this subject as a starting point.

## STEP 2: Here you need to fill out all the DICOM folders that will be included in your analyses.
## List any subfolders in your DICOM structure:
subfol1='Z7T7663_WSC_24_07_05-13_09_05-DST-1_3_12_2_1107_5_2_0_79129'
subfol2='WSC_PROTOCOL_20240705_130943_808000'
rawpath=$datadir$subfol1'/'$subfol2'/'

## STEP 3: List all DICOM names of your funcs, fmaps, and anats
## So all the lines in between quotation marks: ''  needs to match with your raw dicom data
## In the example below, you see 4 func runs magnitude AND phase (separately), ...
## 4 corresponding fmaps (both magnitude and phase), and 5 anat files (INV1, INV2, UNI, SWI, MIP)

declare -a rawfuncdir=($rawpath'3DEPI_PAT3X2_TR2P98S_MAIN_AP_RUN1_E00_M_0011' $rawpath'3DEPI_PAT3X2_TR2P98S_MAIN_AP_RUN2_RR_E00_M_0017' $rawpath'3DEPI_PAT3X2_TR2P98S_MAIN_AP_RUN3_RR_E00_M_0027' $rawpath'3DEPI_PAT3X2_TR2P98S_MAIN_AP_RUN4_RR_E00_M_0033')
declare -a rawphasedir=($rawpath'3DEPI_PAT3X2_TR2P98S_MAIN_AP_RUN1_E00_P_0012' $rawpath'3DEPI_PAT3X2_TR2P98S_MAIN_AP_RUN2_RR_E00_P_0018' $rawpath'3DEPI_PAT3X2_TR2P98S_MAIN_AP_RUN3_RR_E00_P_0028' $rawpath'3DEPI_PAT3X2_TR2P98S_MAIN_AP_RUN4_RR_E00_P_0034')
declare -a rawfmapdir=($rawpath'3DEPI_PAT3X2_TR2P98S_FMAP_PA_RUN1_E00_M_0008' $rawpath'3DEPI_PAT3X2_TR2P98S_FMAP_PA_RUN2_RR_E00_M_0014' $rawpath'3DEPI_PAT3X2_TR2P98S_FMAP_PA_RUN3_RR_E00_M_0024' $rawpath'3DEPI_PAT3X2_TR2P98S_FMAP_PA_RUN4_RR_E00_M_0030')
declare -a rawfmapPdir=($rawpath'3DEPI_PAT3X2_TR2P98S_FMAP_PA_RUN1_E00_P_0009' $rawpath'3DEPI_PAT3X2_TR2P98S_FMAP_PA_RUN2_RR_E00_P_0015' $rawpath'3DEPI_PAT3X2_TR2P98S_FMAP_PA_RUN3_RR_E00_P_0025'  $rawpath'3DEPI_PAT3X2_TR2P98S_FMAP_PA_RUN4_RR_E00_P_0031')
declare -a rawanatdir=($rawpath'MP2RAGE_FATNAVS_0_75ISO_INV1_0004' $rawpath'MP2RAGE_FATNAVS_0_75ISO_INV2_0005' $rawpath'MP2RAGE_FATNAVS_0_75ISO_UNI_IMAGES_0006' $rawpath'SWI_IMAGES_0021' 'MIP_IMAGES(SW)_0022')

## STEP 4: we specify the desired BIDS naming convention (note that it corresponds with STEP 3):
declare -a func=($sub'_task-wmg_run-1_bold' $sub'_task-wmg_run-2_bold' $sub'_task-wmg_run-3_bold' $sub'_task-loc_run-1_bold')
declare -a phase=($sub'_task-wmg_run-1_part-phase_bold' $sub'_task-wmg_run-2_part-phase_bold' $sub'_task-wmg_run-3_part-phase_bold' $sub'_task-loc_run-1_part-phase_bold')
declare -a fmap=($sub'_task-wmg_acq-PA_run-1_bold' $sub'_task-wmg_acq-PA_run-2_bold' $sub'_task-wmg_acq-PA_run-3_bold' $sub'_task-loc_acq-PA_run-1_bold')
declare -a fmapP=($sub'_task-wmg_acq-PA_run-1_part-phase_bold' $sub'_task-wmg_acq-PA_run-2_part-phase_bold' $sub'_task-wmg_acq-PA_run-3_part-phase_bold' $sub'_task-loc_acq-PA_run-1_part-phase_bold')
declare -a anat=($sub'_T1w-INV1' $sub'_T1w-INV2' $sub'_T1w-UNI' $sub'_SWI' $sub'_MIP')

## STEP 5: save this script and submit to Torque or Slurm cluster and sit back. Get yourself a coffee and little snack. You deserved it!
# qsub -l 'walltime=24:00:00,mem=128gb' prepraw7T.sh ## Torque cluster
# sbatch --mem=128G --time=24:00:00 prepraw7T.sh ## Slurm cluster

## Don't change the code below, unless you know what you're doing.
## Loading necessary modules
module load dcm2niix

## This is where your data will end up
subdir=$bidsdir$sub'/'
funcdir=$subdir'func/'
anatdir=$subdir'anat/'
fmapdir=$subdir'fmap/'

nfunc=${#rawfuncdir[@]}
nfmap=${#rawfmapdir[@]}
nanat=${#rawanatdir[@]}

magfunc=()
phafunc=()
mfPOCS=()
pfPOCS=()
mfNORD=()
for (( i=0; i<nfunc; i++ ));
do
magfunc[i]=${func[$i]}'.nii'
phafunc[i]=${phase[$i]}'.nii'
mfPOCS[i]=${func[$i]}'_POCS.nii'
pfPOCS[i]=${phase[$i]}'_POCS.nii'
mfNORD[i]=${func[$i]}'_POCS_NORDIC.nii'
done  

magfmap=()
phafmap=()
mfmPOCS=()
pfmPOCS=()
mfmNORD=()
for (( i=0; i<nfmap; i++ ));
do
magfmap[i]=${fmap[$i]}'.nii'
phafmap[i]=${fmapP[$i]}'.nii'
mfmPOCS[i]=${fmap[$i]}'_POCS.nii'
pfmPOCS[i]=${fmapP[$i]}'_POCS.nii'
mfmNORD[i]=${fmap[$i]}'_POCS_NORDIC.nii'
done

if ( [ ! -d $subdir ] ); then
mkdir $subdir
fi
if ( [ ! -d $funcdir ] ); then
mkdir $funcdir
fi
if ( [ ! -d $anatdir ] ); then
mkdir $anatdir
fi
if ( [ ! -d $fmapdir ] ); then
mkdir $fmapdir
fi

if ( [ ! -d $subdir'derivatives/' ] ); then
mkdir $subdir'derivatives/'
mkdir $subdir'derivatives/figures/'
mkdir $subdir'derivatives/fs/'
mkdir $subdir'derivatives/log/'
mkdir $subdir'derivatives/nii/'
mkdir $subdir'derivatives/pipe/'
mkdir $subdir'derivatives/pipe/anat/'
mkdir $subdir'derivatives/pipe/func/'
mkdir $subdir'derivatives/pipe/fmap/'
mkdir $subdir'derivatives/random/'
mkdir $subdir'derivatives/save/'
mkdir $subdir'derivatives/scripts/'
cp -r $bidsdir$reference_subject'/derivatives/scripts/'* $subdir'derivatives/scripts/'
fi

nfileFunc=()
nfilePhase=()
nfilefmap=()
nfilefmapP=()
for (( i=0; i<nfunc; i++ ));
do
nfileFunc[i]=$(ls ${rawfuncdir[$i]} | wc -l)
done
for (( i=0; i<nfunc; i++ ));
do
nfilePhase[i]=$(ls ${rawphasedir[$i]} | wc -l)
done
for (( i=0; i<nfmap; i++ ));
do
nfilefmap[i]=$(ls ${rawfmapdir[$i]} | wc -l)
done
for (( i=0; i<nfmap; i++ ));
do
nfilefmapP[i]=$(ls ${rawfmapPdir[$i]} | wc -l)
done

## You're doing Essen 7T? Victor Pfaffenrot made your sequence? You need this.
cd $matlabfolder
ISPHASE=0
for (( i=0; i<nfunc; i++ ));
do
if ([ ${nfileFunc[$i]} -gt  ${nfilePhase[$i]} ]); then
matlab -batch "VPF_remove_prescan_normalized_images('${rawfuncdir[$i]}',$ISPHASE)"
fi
done
for (( i=0; i<nfmap; i++ ));
do
if ([ ${nfilefmap[$i]} -gt  ${nfilefmapP[$i]} ]); then
matlab -batch "VPF_remove_prescan_normalized_images('${rawfmapdir[$i]}',$ISPHASE)"
fi
done
cd $rdir

## dcm2niix...
for (( i=0; i<nfunc; i++ ));
do
if ( [ ! -f $funcdir${magfunc[$i]} -a ! -f $funcdir${magfunc[$i]}'.gz' ] ); then
dcm2niix -o $funcdir -f ${func[$i]} -z n ${rawfuncdir[$i]}
fi
if ( [ ! -f $funcdir${phafunc[$i]} -a ! -f $funcdir${phafunc[$i]}'.gz' ] ); then
dcm2niix -o $funcdir -f ${phase[$i]} -z n ${rawphasedir[$i]}
fi
done
for (( i=0; i<nfmap; i++ ));
do
if ( [ ! -f $fmapdir${magfmap[$i]} -a ! -f $fmapdir${magfmap[$i]}'.gz' ] ); then
dcm2niix -o $fmapdir -f ${fmap[$i]} -z n ${rawfmapdir[$i]}
fi
if ( [ ! -f $fmapdir${phafmap[$i]} -a ! -f $fmapdir${phafmap[$i]}'.gz' ] ); then
dcm2niix -o $fmapdir -f ${fmapP[$i]} -z n ${rawfmapPdir[$i]}
fi
done
for (( i=0; i<nanat; i++ ));
do
if ( [ ! -f $anatdir${anat[$i]}'.nii' -a ! -f $anatdir${anat[$i]}'.nii.gz' ] ); then
dcm2niix -o $anatdir -f ${anat[$i]} -z n ${rawanatdir[$i]}
fi
done

for (( i=0; i<nfunc; i++ ));
do
if ( [ -f $funcdir${phase[$i]}'_ph.nii' ] ); then
mv -f $funcdir${phase[$i]}'_ph.nii' $funcdir${phase[$i]}'.nii'
mv -f $funcdir${phase[$i]}'_ph.json' $funcdir${phase[$i]}'.json'
fi
done
for (( i=0; i<nfmap; i++ ));
do
if ( [ -f $fmapdir${fmapP[$i]}'_ph.nii' ] ); then
mv -f $fmapdir${fmapP[$i]}'_ph.nii' $fmapdir${fmapP[$i]}'.nii'
mv -f $fmapdir${fmapP[$i]}'_ph.json' $fmapdir${fmapP[$i]}'.json'
fi
done

## MP2RAGE prep
if ( [ ! -d $subdir'derivatives/pipe/anat/INV2/' ] ); then

cd $matlabfolder
UNI=$anatdir$sub'_T1w-UNI.nii'
INV2=$anatdir$sub'_T1w-INV2.nii'
matlab -batch "presurf_wrap('$UNI','$INV2')"

cd $anatdir
niilist=(*.nii)
tmpnii=${#niilist[@]}
for (( i=0; i<tmpnii; i++ ));
do
gzip --best ${niilist[$i]}
done
cd $anatdir'presurf_MPRAGEise/presurf_UNI/'
niilist=(*.nii)
tmpnii=${#niilist[@]}
for (( i=0; i<tmpnii; i++ ));
do
gzip --best ${niilist[$i]}
done
cd $anatdir'presurf_INV2/'
niilist=(*.nii)
tmpnii=${#niilist[@]}
for (( i=0; i<tmpnii; i++ ));
do
gzip --best ${niilist[$i]}
done

cd $subdir
mv -f $anatdir'presurf_MPRAGEise/presurf_UNI/'* $subdir'derivatives/pipe/anat/'
mkdir $subdir'derivatives/pipe/anat/INV2/'
mv -f $anatdir'presurf_INV2/'* $subdir'derivatives/pipe/anat/INV2/'
rm -f -r $anatdir'presurf_MPRAGEise/'
rm -f -r $anatdir'presurf_INV2/'

fi


## POCS adjustment (script Victor Pfaffenrot)
cd $matlabfolder
for (( i=0; i<nfunc; i++ ));
do
if ( [ ! -f $funcdir${mfPOCS[$i]} -a ! -f $subdir'derivatives/pipe/func/'${mfPOCS[$i]}'.gz' ] ); then
matlab -batch "preproc7T('$funcdir','${magfunc[$i]}','${phafunc[$i]}',6/8)"
mv -f $funcdir'mag_POCS.nii' $funcdir${mfPOCS[$i]}
mv -f $funcdir'pha_POCS.nii' $funcdir${pfPOCS[$i]}
fi
done
for (( i=0; i<nfmap; i++ ));
do
if ( [ ! -f $fmapdir${mfmPOCS[$i]} -a ! -f $subdir'derivatives/pipe/fmap/'${mfmPOCS[$i]}'.gz' ] ); then
matlab -batch "preproc7T('$fmapdir','${magfmap[$i]}','${phafmap[$i]}',6/8)"
mv -f $fmapdir'mag_POCS.nii' $fmapdir${mfmPOCS[$i]}
mv -f $fmapdir'pha_POCS.nii' $fmapdir${pfmPOCS[$i]}
fi
done

## NORDIC denoising (script Steen Moeller)
cd $matlabfolder
for (( i=0; i<nfunc; i++ ));
do
if ( [ ! -f $funcdir${mfNORD[$i]} -a ! -f $subdir'derivatives/pipe/func/'${mfNORD[$i]}'.gz' ] ); then
fn_magn_in=$funcdir${mfPOCS[$i]}
fn_phase_in=$funcdir${pfPOCS[$i]}
fn_out=${func[$i]}'_POCS_NORDIC'
matlab -batch "nordic_wrap('$fn_magn_in','$fn_phase_in','$fn_out','$funcdir')"
fi
done

for (( i=0; i<nfmap; i++ ));
do
if ( [ ! -f $fmapdir${mfmNORD[$i]} -a ! -f $subdir'derivatives/pipe/fmap/'${mfmNORD[$i]}'.gz' ] ); then
fn_magn_in=$fmapdir${mfmPOCS[$i]}
fn_phase_in=$fmapdir${pfmPOCS[$i]}
fn_out=${fmap[$i]}'_POCS_NORDIC'
matlab -batch "nordic_wrap('$fn_magn_in','$fn_phase_in','$fn_out','$fmapdir')"
fi
done

if ( [ -f $funcdir${mfNORD[0]} ] ); then
cd $funcdir
niilist=(*.nii)
tmpnii=${#niilist[@]}
for (( i=0; i<tmpnii; i++ ));
do
gzip --best ${niilist[$i]}
done
mv -f $funcdir*'POCS'* $subdir'derivatives/pipe/func/'
fi

if ( [ -f $fmapdir${mfmNORD[0]} ] ); then
cd $fmapdir
niilist=(*.nii)
tmpnii=${#niilist[@]}
for (( i=0; i<tmpnii; i++ ));
do
gzip --best ${niilist[$i]}
done
mv -f $fmapdir*'POCS'* $subdir'derivatives/pipe/fmap/'

module load anaconda3
export PYTHONPATH="$PYTHONPATH:$homedir"
source activate py311
cd $homedir
python3 -c'from Python.python_scripts.wauwterbids import bids_subtsv_dcm; bids_subtsv_dcm("'"${rawanatdir[0]}"'","'"$bidsdir"'","'"$sub"'")'
conda deactivate

fi






