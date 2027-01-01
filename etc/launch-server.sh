#!/bin/bash

INI=/var/www/html/conf/x2bswf.conf
[ ! -f $INI ] && echo "ERROR: File $INI does not exist" && exit 1

for l in `env`; do 
    e=$(echo "$l" | sed -e 's/\//\\&/g; 1{$s/^$/""/}; 1!s/^/"/; $!s/$/"/')
    k=`echo $e | cut -d'=' -f1`
    grep -E "^$k=" $INI 1>/dev/null 2>/dev/null
    [ $? -eq 0 ] && sed -i -e "s/^$k=.*$/$e/" $INI
done

# Cache issues with Apache EnableSendfile option enabled within a VirtualBox VM (vboxsf )
# See https://stackoverflow.com/questions/6921670/prevent-virtualbox-guest-from-delivering-cached-files
# Very annoying during the development phase
if [ $DEV -eq 1 ]; then
   echo "" >> /etc/apache2/apache2.conf
   sed -i -e "s/^.?EnableSendfile .*$/EnableSendfile off/" /etc/apache2/apache2.conf
   sed -i -e "s/^.?EnableMMAP .*$/EnableMMAP Off/" /etc/apache2/apache2.conf
fi

set -e

# Apache gets grumpy about PID files pre-existing
rm -f /var/run/apache2.pid

echo "Starting apache2 server ..."
exec apache2 -DFOREGROUND

