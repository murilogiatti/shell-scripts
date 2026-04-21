#!/bin/bash
if [ "$1"  == "" ]
then
	echo "Modo de uso: $0 site"
	echo "Exemplo: $0 google.com"
else
wget $1
grep href index.html | cut -d "/" -f 3 | grep "\." | cut -d '"' -f 1 > lista;
for url in $(cat lista);do host $url | grep "has address";done
rm index.html;
fi 
rm lista;
