#!/usr/bin/env bash
# Configuración común a TODOS los nodos (máster y workers).
# Argumento 1: IP del nodo en la red privada (192.168.56.x)
set -euxo pipefail

NODE_IP="$1"
K8S_VERSION="v1.36"
export DEBIAN_FRONTEND=noninteractive

# ---------- 1. Resolución de nombres ----------
grep -q "k8s-master" /etc/hosts.k8s 2>/dev/null || {
  cat <<EOF >> /etc/hosts
192.168.56.10 k8s-master
192.168.56.11 k8s-worker1
192.168.56.12 k8s-worker2
EOF
  touch /etc/hosts.k8s
}

# ---------- 2. Deshabilitar la swap (obligatorio para kubelet) ----------
swapoff -a
sed -i '/\sswap\s/ s/^#*/#/' /etc/fstab

# ---------- 3. Módulos del kernel y parámetros de red ----------
cat <<EOF > /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF
modprobe overlay
modprobe br_netfilter

cat <<EOF > /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF
sysctl --system

# ---------- 4. Runtime de contenedores: containerd ----------
apt-get update
apt-get install -y containerd apt-transport-https ca-certificates curl gpg
mkdir -p /etc/containerd
containerd config default > /etc/containerd/config.toml
# kubelet y containerd deben usar el mismo driver de cgroups (systemd)
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
systemctl restart containerd
systemctl enable containerd

# ---------- 5. kubeadm, kubelet y kubectl (repositorio pkgs.k8s.io) ----------
mkdir -p -m 755 /etc/apt/keyrings
curl -fsSL "https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/Release.key" \
  | gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/ /" \
  > /etc/apt/sources.list.d/kubernetes.list
apt-get update
apt-get install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl

# Con Vagrant hay 2 interfaces (NAT + red privada): forzamos la IP de la red privada
echo "KUBELET_EXTRA_ARGS=--node-ip=${NODE_IP}" > /etc/default/kubelet
systemctl enable kubelet
systemctl restart kubelet
