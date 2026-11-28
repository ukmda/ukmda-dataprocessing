# Copyright (C) 2018-2023 Mark McIntyre 
#
# powershell script to upload an extra video or image of an event, given a trajectory ID 

$loc = get-location
if ($args.count -lt 1) {
    write-output "Usage: addVideoorImg.ps1 trajpath"
    write-output "  First create a folder for the trajectory eg 20241113_192754.345_UK"
    write-output "  Copy any additional mp4, mov or jpgs into it, then run this script"
    exit
}else {
    $inf = $args[0]
}

$fn = $inf.replace('\','/')
$basefn = (python -c "import os;fname=os.path.split('$fn')[1];print(fname)")
$barefn = (python -c "import os;fname=os.path.splitext('$fn')[0];print(os.path.split(fname)[1])")
$outfn = "o_" + $barefn + ".mp4"
$outf = $inf.replace($basefn, $outfn)

& 'C:\Program Files (x86)\WinFF\ffmpeg' -y -i $inf -crf 18.0 -vcodec libx264 -filter:v scale=1920:1080 -preset veryslow  -ar 48000 -b:a 192k -coder 1 -flags +loop -cmp chroma -partitions +parti4x4+partp8x8+partb8x8 -me_method hex -subq 6 -me_range 16 -g 250 -keyint_min 25 -sc_threshold 40 -i_qfactor 0.71 -b_strategy 1 -threads 0 "$outf"