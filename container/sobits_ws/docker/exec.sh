#!/bin/bash

# Load environment variables
if [[ -f ".env" ]]; then
  source .env
else
  echo ".env not found"; exit 1
fi

PROJECT_NAME=${CONTAINER_NAME}

# Check if container is running
if [ ! "$(docker ps -q -f name=${CONTAINER_NAME})" ]; then
    echo "Container ${CONTAINER_NAME} is not running."
    echo "Please run './up.sh' first to start the container."
    exit 1
fi

# Select service name based on COMPUTE_TYPE
if [ "${COMPUTE_TYPE}" = "cpu" ]; then
    SERVICE_NAME="sobits-container"
elif [ "${COMPUTE_TYPE}" = "gpu" ]; then
    SERVICE_NAME="sobits-container-gpu"
else
    echo "Error: Invalid COMPUTE_TYPE '${COMPUTE_TYPE}' in .env"
    exit 1
fi

# Keep the host shell's CPU set inside the container when it is restricted (isolcpus, taskset, cpuset);
# Docker would otherwise allow every CPU. Unrestricted hosts get a plain shell.
SHELL_CMD=(/bin/bash)
ALLOWED=$(awk '/Cpus_allowed_list/{print $2}' /proc/self/status)
N_ALLOWED=$(echo "${ALLOWED}" | awk -F, '{n=0; for(i=1;i<=NF;i++){k=split($i,r,"-"); n+=(k==2)?r[2]-r[1]+1:1} print n}')
if [ -n "${ALLOWED}" ] && [ "${N_ALLOWED}" -lt "$(getconf _NPROCESSORS_ONLN)" ]; then
    SHELL_CMD=(taskset -c "${ALLOWED}" /bin/bash)
fi

echo "Entering container: ${CONTAINER_NAME}"
docker compose -p ${PROJECT_NAME} exec -it --user ${USERNAME} ${SERVICE_NAME} "${SHELL_CMD[@]}"
