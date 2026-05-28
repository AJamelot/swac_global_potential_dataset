#!/bin/bash
```
# Author  : Anthony JAMELOT, LDG-Tahiti 
# Purpose : Extract a 15km long depth profiles along coastline
#          every 10 kilometers
# Requirements:
#	* GMT6
#
```

YEAR=2026 # Gebco YEAR edition
GEBCODIR=~/Documents/GEBCO/GEBCO_${YEAR}
GEBCO=$GEBCODIR/GEBCO_${YEAR}.nc # Default path to GEBCO file
RESc=f # GMT coastline resolution
RESd=0.01 # Intermediate degree resolution to extract coastline ~ 2km
PROFLENGTH=30 # km
PROFRES=0.3 # km
COASTSTEP=20 # km Distance step along coast to extratct a depth/topo/profile
DOMAIN=-180/180/-40/40 # Degrees lon_min/lon_max/lat_min/lat_max
TMPDIR=./tmp # Temporary files ( can beremoved after extraction completed
OUTPUT=./output # Directory for final outputs
MINDEPTH=-950 # Min Depth to enable a SWAC capability profile

usage() {
    cat << EOF
-------------------------
Usage: $0 [options]

Options:
  --year       <YEAR/INTEGER> ... Year to process [default $YEAR)
  --outputdir  <FILE> ........... Output dir path [default $OUTPUT]
  --gebcodir   <DIR> ............ GEBCO root directory path ( where GEBCO_<YEAR>.nc have been saved) 
                                  [default $GEBCODIR]
  --gebco      <FILE> ........... GEBCO file directly to use [default: $GEBCO] 
  --domain     <minLON/maxLON/minLAT/maxLAT> Extraction zone [default: $DOMAIN]
  --proflength <INTEGER> ........ Total profile length in KM to extract  [default $PROFLENGTH]
  --profres    <INTEGER/FLOAT> .. Profile sampling in KM to extract depth from GEBCO  [default and min $PROFRES]
  --coaststep  <INTEGER> ........ Distance step in KM along coast to extract profiles [default $COASTSTEP]
  --mindepth   <INTEGER> ........ Depth are negative values, so give the minimal requested depth you 
                                  want to select relevant cross profiles. [default: $MINDEPTH m]

  -h, --help   .................. Show this help message

Example:

  Extract orthogonal bathymetry/topography profile every 10 km along coastline, 
  each profile has a total length of 20km meaning 10 km towards ocean and 10 km towards land.
  Also each profiles will be extracted with the default spatial resolution of 0.3 meters

  $0 --year 2024 --gebco /data/GEBCO/GEBCO_2024.nc --domain -180/180/-60/60  --proflength 20 --coaststep 10 

--------------------------
EOF
}


# Function that checks and retrieves arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --year)
                YEAR="$2"
                shift 2
                ;;
            --outputdir)
                OUTPUT="$2"
                shift 2
                ;;
            --gebcodir)
                GEBCODIR="$2"
                shift 2
                ;;
	    --gebco)
                GEBCO="$2"
                shift 2
                ;;
	    --mindepth)
                MINDEPTH="$2"
                shift 2
                ;;
	    --domain)
                DOMAIN="$2"
                shift 2
                ;;
	    --coaststep)
                COASTSTEP="$2"
                shift 2
                ;;
	    --proflength)
                PROFLENGTH="$2"
                shift 2
                ;;
	    --profres)
                PROFRES="$2"
                shift 2
                ;;
	    -h|--help)
                usage
                exit 0
		;;
            *)
                echo "ERROR :: Unknown option: $1"
		usage
                exit 1
                ;;
        esac
    done
}

##-------------------------------------------------------------------
##  Checking availablility of tools required for processing
if command -v gmt --version >/dev/null 2>&1; then
    echo " GMT $(gmt --version) is available"
else
    echo "ERROR: Tool GMT6 not found, please install the package before using this script"
    echo " RHEL  : sudo dnf install GMT"
    echo " DEBIAN: sudo apt install GMT"
    exit 1
fi

if command -v awk -V >/dev/null 2>&1; then
    echo " $(awk -V|head -1) is available"
else
    echo "ERROR: Linux commandline tool not found, please install the package before using this script"
    echo " RHEL  : sudo dnf install gawk"
    echo " DEBIAN: sudo apt install gawk"
    exit 1
fi
##------------------------------------------------------------------
## Parce arguments
parse_args "$@"

##-------------------------------------------------------------------
## Check parameters

if [ ! -e $GEBCO ] ; then
    echo " ERROR :: GEBCO file '$GEBCO' not found"
    usage
    exit 1
fi


##-------------------------------------------------------------------
##  EXTRACT COASTLINE FROM A COMMON SOURCE -- INDEPENDANT FROM GEBCO DATASET ITSELF
##

mkdir -p $TMPDIR
mkdir -p $OUTPUT

echo "----------------------------------------------"
echo " STEP 1. -- COASTLINE EXTRACTION           ..."
echo "----------------------------------------------"
if [ ! -e coastline_${COASTSTEP}km.xy ] ; then
    if [  ! -e $TMPDIR/landmaskF_${RESd}deg.grd ] ; then
	echo " + Generate an ocean mask from GMT (high resolution level) ocean = 0 / others = 1"
	gmt grdlandmask -Df -R$DOMAIN -I${RESd}d/${RESd}d -N0/1/1/1/1 -E1 -rp -G$TMPDIR/landmaskF_${RESd}deg.grd
    fi

    if [[ ! -e $TMPDIR/landmaskPF_${RESd}deg.grd && -e input/PF_mask_islands.xy ]] ; then
	echo " + Add French Polynesian islands mask into the global landmask"
	gmt grdmask input/PF_mask_islands.xy -R$DOMAIN -I${RESd}d/${RESd}d -NNaN/1/1 -rp -G$TMPDIR/PF_mask_${RESd}deg.grd
	gmt grdmath $TMPDIR/PF_mask_${RESd}deg.grd $TMPDIR/landmaskF_${RESd}deg.grd DENAN = $TMPDIR/landmaskPF_${RESd}deg.grd
	echo " + Extract the coarser coastline (from a $RESd deg resolution) by checking contour 1"
	gmt grdcontour $TMPDIR/landmaskPF_${RESd}deg.grd -C1 -D$TMPDIR/maskF_${RESd}deg_%.0f.xy
    else
	echo " + Extract the coarser coastline (from a $RESd deg resolution) by checking contour 1"
	gmt grdcontour $TMPDIR/landmaskF_${RESd}deg.grd -C1 -D$TMPDIR/maskF_${RESd}deg_%.0f.xy
    fi
    echo " + Resample the coastline point to every $res km" 
    gmt sample1d $TMPDIR/maskF_${RESd}deg_1.xy -Ar -T${COASTSTEP}k > coastline_${COASTSTEP}km.xy
    #cp maskF_${resd}deg_1.xy coastline_${res}km.xy
    echo " * Coastline constructed for domain : $DOMAIN"
    gmt gmtinfo coastline_${COASTSTEP}km.xy
else
    echo " *** File coastline_${COASTSTEP}km.xy already generated, skipping this step. ***"
    gmt gmtinfo coastline_${COASTSTEP}km.xy
fi
echo "----------------------------------------------"
echo " STEP 2. -- DEPTH/TOPO PROFILE EXTRACTION  ..."
echo "----------------------------------------------"
mkdir -p $OUTPUT
profiles=profilesGEBCO${YEAR}_res${PROFRES}km_length${PROFLENGTH}km_every${COASTSTEP}km.txt
if [ ! -e $OUTPUT/$profiles ] ; then
    echo " + Extracting all the orthogonal depth profile on each contour points..."
    ## DEPTH ARE IN COLUMN 5 OF EXTRACTED PROFILES
    gmt grdtrack coastline_${COASTSTEP}km.xy -G$GEBCO -C${PROFLENGTH}k/${PROFRES} -Af -Vt > $OUTPUT/$profiles
    # Stacking option ::  -Sa+s$OUTPUT/$profiles.stacked
    echo " + Extraction finished." 
else
    echo " *** Depth & Topo profiles haven been already generated ***"
    echo " Check the file $OUTPUT/$profiles"
fi

echo "----------------------------------------------"
echo " STEP 3. -- DEPTH/TOPO PROFILE ANALYSIS    ..."
echo "----------------------------------------------"
echo " Analysis of $OUTPUT/$profiles ..."

awk '$1 == ">" {print NR,$7}' $OUTPUT/$profiles|sed -e 's/\// /g' > $TMPDIR/tmp.segments
nseg=$(wc -l $TMPDIR/tmp.segments|awk '{print $1}')
echo " + Total number of profiles : $nseg"
sp=$(awk 'NR == 1 {print $1}' $TMPDIR/tmp.segments)
ep=$(awk 'NR == 2 {print $1}' $TMPDIR/tmp.segments)
Nprof=$(echo "$ep - $sp - 1"|bc)
Cprof=$(echo "($ep - $sp)/2"|bc)
echo " + Number of points per profiles : $Nprof/$Cprof"


# Define filename
swac=SWAC_analyis_GEBCO${YEAR}_res${PROFRES}km_length${PROFLENGTH}km_every${COASTSTEP}km.txt
swacprofiles=SWAC_Deep${MINDEPTH}mProfiles_GEBCO${YEAR}_res${PROFRES}km_length${PROFLENGTH}km_every${COASTSTEP}km.txt


if [ ! -e $OUTPUT/$swac ] ; then
    echo "# Coastline centered point of profile and maximal depth profile evaluation"  > $OUTPUT/$swac
    echo "# [longitude] [latitude] [SWAC capacity True=1|False=0 if depth along profile is <= $MINDEPTH m]" >> $OUTPUT/$swac
    awk '
BEGIN {
 OFS="\t"
}	  
	  
# Start of a new block
/^>/ {	
     
    # Process previous block
    if (started) {
           # Check that the profiles has at least a correct length
           # If nor declare profile as wrong == 2
           if ( first3 >= -1.*'$PROFLENGTH'/4. || last3  <= '$PROFLENGTH'/4. ) {
	   	   found=2
	    }
	    #if (first5 <= '$MINDEPTH' && last5 <= '$MINDEPTH') {
            #   found = 2
    	    #}
            #if (left5 < 0 && right5 < 0) {
            #   found = 2
    	    #}
            
            # write summary
            print lon, lat, found >> "'$OUTPUT/$swac'"

            # save full block if condition matched
            if (found == 1) {
                # decide order based on first vs last value of col 5
                # SO all profiles have the same direction comes from maxdepth --> mindepth/maxtopo
                if (first5 > last5) {
                    # reverse block
                    n = split(block, lines, "\n")
                    print lines[1] >> "'$OUTPUT/$swacprofiles'"
                    #print "Reversing Profile", lines[1]
                    for (i = 2; i <= n; i++) {
		        line=lines[i]
                        if (line == "") continue
                        nf = split(line, f, " ")
                        # Reverse sign of the distance so the reorder is correct
			f[3] *= -1
                        # rebuild line
                        out = f[1]
                        for (j = 2; j <= nf; j++) {
                               out = out OFS f[j]
                        }
			print out >> "'$OUTPUT/$swacprofiles'"
                        # print lines[i] >> "'$OUTPUT/$swacprofiles'"
		    }
                   print "\n\n" >> "'$OUTPUT/$swacprofiles'"
                }else {
            	   # normal order
                   print block >> "'$OUTPUT/$swacprofiles'"
	        }
            }	
    }

    # initialize new block
    started = 1
    line_in_block = 0
    found = 0
    first5 = 0
    last5 = 0
    first3=-15
    last3=15
    left5 = 0
    right5 = 0
    # store block content
    block = $0 "\n"

    next
}

{
    line_in_block++

    # append current line to block
    if (line_in_block < '$Nprof') {
        block = block $0 "\n"
    } else {
        block = block $0 "\n\n"
    }
    # coordinates from line 51 in block ( the middle point)
    if (line_in_block == 1) {
        first5=$5
	first3=$3
    }
    if (line_in_block == '$Cprof'-5) {
        left5=$5
    }
    # coordinates from line 51 in block ( the middle point)
    if (line_in_block == '$Cprof') {
        lon = $1
        lat = $2
    }
    if (line_in_block == '$Cprof'+5) {
        right5=$5
    }
    if (line_in_block == '$Nprof') {
        last5=$5
	last3=$3
    }
   
    # test column 5
    if ($5 <= '$MINDEPTH') {
        found = 1
    }
}

END {

    # process last block
    if (started) {

        if ( first3 >= -1.*'$PROFLENGTH'/4. || last3  <= '$PROFLENGTH'/4. ) {
	    found=2
	}
	#if (first5 <= '$MINDEPTH' && last5 <= '$MINDEPTH') {
        #       found = 2
    	#}
        # Ignore profile that each side of centered points ar underwater
	#if (left5 < 0 && right5 < 0) {
        #       found = 2
    	#}  
        print lon, lat, found >> "'$OUTPUT/$swac'"

        if (found == 1) {
	    if (first5 > last5) {
                # reverse block order by changing  3rd colomn sign
                n = split(block, lines, "\n")
                print lines[1] >> "'$OUTPUT/$swacprofiles'"
                #print "Reversing Profile", lines[1]
                for (i = 2; i <= n; i++) {
		    line=lines[i]
                    if (line == "") continue
                    nf = split(line, f, " ")
                    # Reverse sign of the distance so the reorder is correct
		    f[3] *= -1
                    # rebuild line
                    out = f[1]
                    for (j = 2; j <= nf; j++) {
                       out = out OFS f[j]
                    }
		    print out >> "'$OUTPUT/$swacprofiles'"
		}
                print "\n\n" >> "'$OUTPUT/$swacprofiles'"
            }else {
            	# normal order
                print block >> "'$OUTPUT/$swacprofiles'"
	    }
        }
    }
}
' $OUTPUT/$profiles

else
    echo " *** Quick SWAC Analysis for Deep Depth profiles and selection done ***"
fi


awk '
{
    total++
    if ($3 == 0) zero++
    else if ($3 == 1) one++
    else if ($3 == 2) two++
}
END {
    printf " Total Profiles Available: %d\n", total-2
    printf "    *  Rejected profiles: %d (%.2f%%)\n", two, (two/(total-2))*100
    printf "    * WITH SWAC capacity: %d (%.2f%%/all) -> (%.2f%%)\n", one, (one/(total-2))*100,(one/(one+zero))*100
    printf "    *   NO SWAC capacity: %d (%.2f%%/all) -> (%.2f%%)\n", zero, (zero/(total-2))*100,(zero/(one+zero))*100

}' $OUTPUT/$swac




echo ""
echo "----------------------------------------------"
echo " STEP 4. -- PLOT RESULTS ..."
echo "----------------------------------------------"
outfile=$OUTPUT/SWAC_availability_GEBCO${YEAR}

## Generate a GNUPLOT script to plot all stacked selected profiles
PROFHALF=$(echo "(${PROFLENGTH}/2.0)+1"|bc)
cat > $TMPDIR/plotSWAC$YEAR.gnu <<EOF
set term pngcairo enhanced size 800,800
set output "${outfile}_selected_stacked_profiles.png"
set xrange [-${PROFHALF}:${PROFHALF}]
set xlabel "Distance along orthogonal profiles centered on coastline (Kilometers)"
set ylabel "Depth/Altitude (Meters)"
set title "All selected SWAC with depth capacity profiles from GEBCO-${YEAR} (Treshold: < ${MINDEPTH} m)"
set grid
plot '${OUTPUT}/${swacprofiles}' u 3:5 w l lc rgb "#800020FF" t ""
EOF

if command -v gnuplot --version >/dev/null 2>&1; then
    echo "$(gnuplot --version) is available"
    gnuplot $TMPDIR/plotSWAC$YEAR.gnu
else
    echo "ERROR: Tool GMT6 not found, please install the package before using this script"
    echo " RHEL  : sudo dnf install GMT"
    echo " DEBIAN: sudo apt install GMT"
    exit 1
fi


## PLOT RESULTS
gmt set PS_MEDIA 1920x1300 MAP_FRAME_TYPE plain MAP_FRAME_WIDTH 0.1p  MAP_TITLE_OFFSET -0.2c
gmt set PS_PAGE_ORIENTATION landscape
gmt set MAP_LOGO_POS TL/1.5c/0.4c FORMAT_TIME_STAMP "Study using GEBCO $YEAR - A.Jamelot"
gmt set FONT_LABEL Helvetica-Narrow FONT_TITLE 14p,Helvetica FONT_ANNOT_SECONDARY Helvetica-Narrow FONT_ANNOT_PRIMARY Helvetica-Narrow
## PALETTE V3 VERT JAUNE ORANGE ROUGE FOR COASTAL IMPACT
cat << fin > $TMPDIR/gSWAC.cpt
-0.5	212	0	0	0.5	212	0	0   L ;No
0.5     32	204	32 	1.5	32	204	32  L ;Yes
1.5     128	128	128     2.5     128	128	128 L ;Error
B	156	238	255
F	204     0       204
N	128	128	128
fin
echo " Begin to plot ...."
# BEGIN GMT 6
# Sub tropical domain
uplimit=$(echo $DOMAIN|sed -e 's/\// /g'|awk '{print $4}')
botlimit=$(echo $DOMAIN|sed -e 's/\// /g'|awk '{print $3}')

gmt begin $outfile ps
gmt coast -R-180/180/-60/60 -JQ200/0/55c -Clightblue -Swhite -D$res -W- -t30% -X1c -Y1c -Ba30f10 -BWSne+t"Global SWAC pipe "$(echo "(${PROFLENGTH}/2.0)"|bc)" km length implementation capacity between $uplimit N $botlimit S using GEBCO $YEAR" --MAP_ANNOT_OFFSET_PRIMARY=0.05i --FONT_ANNOT_PRIMARY=12p,Helvetica-Narrow,black --PS_PAGE_ORIENTATION=landscape
gmt coast -Ggray -Di -W- -t80%
gmt coast -W0.03p -Di

# Sub tropical domain
uplimit=$(echo $DOMAIN|sed -e 's/\// /g'|awk '{print $4}')
botlimit=$(echo $DOMAIN|sed -e 's/\// /g'|awk '{print $3}')
cat > $TMPDIR/upperline.txt<<EOF
0 $uplimit
180 $uplimit
-180 $uplimit
0 $uplimit
EOF
gmt plot $TMPDIR/upperline.txt -Ap -W1p,red,- -t70%
cat > $TMPDIR/lowerline.txt<<EOF
0 $botlimit
180 $botlimit
-180 $botlimit
0 $botlimit
EOF
gmt plot $TMPDIR/lowerline.txt -Ap -W1p,red,- -t70%

awk '$3 == 0 {print $0 }' $OUTPUT/$swac > $TMPDIR/noSWAC.txt
awk '$3 == 1 {print $0 }' $OUTPUT/$swac > $TMPDIR/SWAC.txt
awk '$3 == 2 {print $0 }' $OUTPUT/$swac > $TMPDIR/rejected.txt
gmt plot $TMPDIR/noSWAC.txt -Sc0.1c -C$TMPDIR/gSWAC.cpt -t80%
gmt plot $TMPDIR/rejected.txt -Sc0.1c -C$TMPDIR/gSWAC.cpt -t60%
gmt plot $TMPDIR/SWAC.txt -Sc0.2c -C$TMPDIR/gSWAC.cpt -U -t40%

gmt colorbar -C$TMPDIR/gSWAC.cpt -DjLB+w5c/0.6c+o2.2/1.5c+h  -L0.5 --FONT_LABEL=14p,Helvetica,black
# -By+l"SWAC possibility"
gmt end
echo " Convert PS file to $outfile.png ..."
gmt psconvert $outfile.ps -A+n -Tg -E96 -Z
#display $outfile.png


exit
