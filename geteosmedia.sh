#!/bin/bash

file="${1:-eosscript.json}"
sourcejson=`cat $file`
path="$(cd "$(dirname "$1")"; pwd)/$(basename "$2")"


if [ -f "$file" ]; then
    echo "Reading JSON from $flie"
else
    echo "Can't find $file"
    exit 1
fi

dest="${path}timg"

if jq -e . >/dev/null 2>&1 <<<"$sourcejson"; then
     echo "Downliading audio for $1 to $dest"
else
    echo "Invalid JSON file $1"
    exit 1
fi

dest="${path}timg/tb_xl"

if [ -d "$path" ]; then
    echo "Downloading gallery images to $dest"
else
    echo "Invalid directory: $path"
    exit 1
fi

#file='../tots.json'

result=( $(cat "$file" | jq --raw-output '.galleries | values[] | .images | values[] | .hash') )
fresult=( $(cat "$file" | jq --compact-output '.files | values[]') )


gallerycount="${#result[@]}"
filecount="${#fresult[@]}"
totalcount=$(($gallerycount + $filecount))
newfiles=0
skippedfiles=0

function ProgressBar {
    let _progress=(${1}*100/${2}*100)/100
    let _done=(${_progress}*4)/10
    let _left=40-$_done
    _fill=$(printf "%${_done}s")
    _empty=$(printf "%${_left}s")
    printf "\rProgress : [${_fill// /#}${_empty// /-}] ${_progress}%% (${1}/${2})"
}

#echo "TOTAL FILES: $totalcount"
counter=0

mkdir -p $dest


for hash in "${result[@]}"; do
    url="https://media.milovana.com/timg/tb_xl/$hash.jpg"
    lfile="$dest/$hash.jpg"

    if [ -f "$lfile" ]; then
       let "skippedfiles=skippedfiles+1"
    else
       let "newfiles=newfiles+1"
       wget -q $url -P "$dest"
    fi
    let "counter=counter+1"
    ProgressBar ${counter} ${totalcount}

done

result=( $(cat "$file" | jq --compact-output '.files | values[]') )

#echo "Downaloding files"

for item in "${result[@]}"; do
    hash=$(jq --raw-output '.hash' <<< "$item")
    type=$(jq --raw-output '.type' <<< "$item")
    if [ $type = "audio/mpeg" ]; then
        url="https://media.milovana.com/timg/$hash.mp3"
        dest="${path}timg"
        lfile="$dest/$hash.mp3"
    else
        url="https://media.milovana.com/timg/tb_xl/$hash.jpg"
        dest="${path}timg/tb_xl"
        lfile="$dest/$hash.jpg"
    fi

    if [ -f "$lfile" ]; then
       let "skippedfiles=skippedfiles+1"
    else
       let "newfiles=newfiles+1"
        wget -q $url -P $dest
    fi
    let "counter=counter+1"
    ProgressBar ${counter} ${totalcount}
done

echo ""
echo "Download complete"
echo "New files downloaded: $newfiles"
echo "Existing files skipped: $skippedfiles"
