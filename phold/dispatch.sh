#!/bin/bash
#SBATCH -N 1
#SBATCH -n 1
#SBATCH -A tcl
#SBATCH -J SSTBENCH_GRID_JOB
#SBATCH --partition normal

#-- To request 160 ranks use -N 4 -n 160 (override in sbatch command line)
#-- the `-A tcl` directive should not be changed
#-- you can change `normal` to `largemem` if you want the 1TB memory nodes (but there are currently only three)
#-- the `-J SST_JOB` will "name" the job.  That way you can see it running when you use the `squeue` command

# gizmo
#  72 nodes
#  40 physical cores per nodes, 80 processes per node
#  72x40 = 2880 Ranks ( or 5760 using 80 )
#  Big nodes have a TByte

# NFS (home directory) is 10GbE shared
# /scratch/$USER is Infiniband

set -x

export OMPI_MCA_orte_base_help_aggregate=0

#-- module load anything you need to here
#module load openmpi4/4.1.4

scriptDir="$(dirname "$(scontrol show job "$SLURM_JOB_ID" | awk -F= '/Command=/{print $2}')")"
echo "$scriptDir"

nodeCount=$1
ranksPerNode=$2
threadCount=$3
width=$4
height=$5
eventDensity=$6
ringSize=$7
timeToRun=$8
smallPayload=$9
largePayload=${10}
largeEventFraction=${11}
imbalanceFactor=${12}
componentSize=${13}
prefix=${14}

tmpFile=${prefix}.tmp
timeFile=${prefix}.time
outFile=${prefix}.err
outDir=${prefix}_dir


simFlags="--height $height --width $width --eventDensity $eventDensity --timeToRun ${timeToRun}ns --numRings $ringSize --smallPayload $smallPayload --largePayload $largePayload --largeEventFraction $largeEventFraction --imbalance-factor $imbalanceFactor --componentSize $componentSize"

sstFlags="--print-timing-info=3 --parallel-load=SINGLE ${scriptDir}/phold_dist.py"

mkdir $outDir
cd $outDir
rm $timeFile
touch $timeFile

prun sst $sstFlags -- $simFlags 1> $tmpFile 2> $outFile

grep "├ ■ build" -A 2 $tmpFile | grep "Duration: " |  awk '{print $5}' > $timeFile
grep "  ├ ■ run" -A 2 $tmpFile | grep "Duration: " |  awk '{print $4}' >> $timeFile
grep "Max Resident Set Size:" $tmpFile | awk -F': *' '{print $2}' >> $timeFile
grep "Approx. Global Max RSS Size:" $tmpFile | awk -F': *' '{print $2}' >> $timeFile


cd -
