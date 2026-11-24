#!/usr/bin/env bash
# Configuración del nodo máster (plano de control).
# Argumento 1: IP del máster en la red privada
set -euxo pipefail

MASTER_IP="$1"
POD_CIDR="10.244.0.0/16"   # rango por defecto de Flannel

# ---------- 1. Inicializar el plano de control ----------
if [ ! -f /etc/kubernetes/admin.conf ]; then
  kubeadm init \
    --apiserver-advertise-address="${MASTER_IP}" \
    --pod-network-cidr="${POD_CIDR}" \
    --node-name=k8s-master
fi

# ---------- 2. kubectl para root y para el usuario vagrant ----------
export KUBECONFIG=/etc/kubernetes/admin.conf
mkdir -p /root/.kube /home/vagrant/.kube
cp -f /etc/kubernetes/admin.conf /root/.kube/config
cp -f /etc/kubernetes/admin.conf /home/vagrant/.kube/config
chown -R vagrant:vagrant /home/vagrant/.kube

# ---------- 3. CNI: Flannel ----------
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml

# Flannel debe usar la interfaz de la red privada, no la NAT (misma IP en todas las VMs)
IFACE=$(ip -o -4 addr show | awk -v ip="${MASTER_IP}" '$4 ~ "^"ip"/" {print $2}')
if ! kubectl -n kube-flannel get ds kube-flannel-ds -o jsonpath='{.spec.template.spec.containers[0].args}' | grep -q -- "--iface="; then
  kubectl -n kube-flannel patch ds kube-flannel-ds --type=json \
    -p "[{\"op\":\"add\",\"path\":\"/spec/template/spec/containers/0/args/-\",\"value\":\"--iface=${IFACE}\"}]"
fi

# ---------- 4. metrics-server (necesario para el HPA) ----------
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
if ! kubectl -n kube-system get deploy metrics-server -o jsonpath='{.spec.template.spec.containers[0].args}' | grep -q -- "--kubelet-insecure-tls"; then
  kubectl -n kube-system patch deployment metrics-server --type=json \
    -p '[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
fi

# ---------- 5. Comando de unión para los workers (carpeta compartida /vagrant) ----------
kubeadm token create --print-join-command > /vagrant/join.sh
chmod +x /vagrant/join.sh

# ---------- 6. Esperar a que el máster esté Ready ----------
kubectl wait --for=condition=Ready node/k8s-master --timeout=300s
kubectl get nodes -o wide
