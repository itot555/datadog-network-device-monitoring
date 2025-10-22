#! /bin/bash -e

set -e

exec > >(sudo tee /var/log/user-data.log|logger -t user-data -s 2>/dev/console) 2>&1

#------------------------------------------------------------------------------
# Configure ssh key
#------------------------------------------------------------------------------

echo "${COMMON_PUBLIC_KEY}" >> /home/vyos/.ssh/authorized_keys
echo "${COMMON_PRIVATE_KEY}" > /home/vyos/.ssh/id_rsa
chmod 600 /home/vyos/.ssh/id_rsa
chown vyos:vyos /home/vyos/.ssh/authorized_keys
chown vyos:vyos /home/vyos/.ssh/id_rsa
