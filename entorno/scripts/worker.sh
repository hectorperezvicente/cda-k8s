#!/usr/bin/env bash
# Unión de un worker al clúster usando el comando generado por el máster.
set -euxo pipefail

if [ -f /etc/kubernetes/kubelet.conf ]; then
  echo "Este nodo ya pertenece al clúster."
  exit 0
fi

if [ ! -f /vagrant/join.sh ]; then
  echo "ERROR: no existe /vagrant/join.sh. Levanta primero el máster: vagrant up k8s-master" >&2
  exit 1
fi

bash /vagrant/join.sh
