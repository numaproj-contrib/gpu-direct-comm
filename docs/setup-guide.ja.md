# 環境セットアップ

このガイドは gpu-direct-comm で使用する環境の構築方法を説明します。自分の用途に合ったセクションを選んでください。

> このドキュメントは [setup-guide.md](./setup-guide.md)（英語版）の日本語訳です。内容に差異がある場合は英語版を正としてください。

## 目次


- [ローカルクラスタ](#ローカルクラスタ)
  - [0. 必要なツール](#0-必要なツール)
  - [1. 前提環境（クラスタ + Numaflow）](#1-前提環境クラスタ--numaflow)
    - [1-1. k3d クラスタの作成](#1-1-k3d-クラスタの作成)
    - [1-2. Numaflow のインストール](#1-2-numaflow-のインストール)
    - [1-3. InterStepBufferService (ISBSvc) の作成](#1-3-interstepbufferservice-isbsvc-の作成)
  - [2. ワーカーノードのセットアップ](#2-ワーカーノードのセットアップ)
    - [2-1. dummy インターフェースの作成](#2-1-dummy-インターフェースの作成)
  - [3. クラスタのセットアップ](#3-クラスタのセットアップ)
    - [3-1. Pod にインタフェースを割り当てるための準備](#3-1-pod-にインタフェースを割り当てるための準備)
      - [3-1-1. DRANET のインストール](#3-1-1-dranet-のインストール)
      - [3-1-2. DeviceClass の作成](#3-1-2-deviceclass-の作成)
    - [3-2. インタフェースに IP を付けるための準備](#3-2-インタフェースに-ip-を付けるための準備)
      - [3-2-1. whereabouts のインストール](#3-2-1-whereabouts-のインストール)
    - [3-3. gpu-direct-comm のインストール](#3-3-gpu-direct-comm-のインストール)
      - [3-3-1. cert-manager のインストール](#3-3-1-cert-manager-のインストール)
      - [3-3-2. gpu-direct-comm CRD のインストール](#3-3-2-gpu-direct-comm-crd-のインストール)
      - [3-3-3. gpu-direct-comm controller manager のデプロイ](#3-3-3-gpu-direct-comm-controller-manager-のデプロイ)
      - [3-3-4. webhook-whereabouts-numanetwork のビルドとデプロイ](#3-3-4-webhook-whereabouts-numanetwork-のビルドとデプロイ)
      - [3-3-5. DRANET の BYODP webhook 連携設定](#3-3-5-dranet-の-byodp-webhook-連携設定)
      - [3-3-6. CoreDNS etcd バックエンドのセットアップ](#3-3-6-coredns-etcd-バックエンドのセットアップ)
  - [4. スクリプト](#4-スクリプト)
    - [4-1. 確認スクリプト](#4-1-確認スクリプト)
- [ベアメタルクラスタ](#ベアメタルクラスタ)
  - [0. 前提条件](#0-前提条件)
    - [0-1. ハードウェア前提条件](#0-1-ハードウェア前提条件)
      - [0-1-1. GPU](#0-1-1-gpu)
      - [0-1-2. d-plane NIC](#0-1-2-d-plane-nic)
      - [0-1-3. GPU と NIC のトポロジ](#0-1-3-gpu-と-nic-のトポロジ)
    - [0-2. 必要なツール](#0-2-必要なツール)
  - [1. 前提環境（クラスタ・GPU・DRA・Numaflow）](#1-前提環境クラスタgpudranumaflow)
  - [2. ワーカーノードのセットアップ](#2-ワーカーノードのセットアップ-1)
    - [2-1. NIC](#2-1-nic)
      - [2-1-1. RDMA 対応 NIC が認識されていることを確認する](#2-1-1-rdma-対応-nic-が認識されていることを確認する)
      - [2-1-2. DOCA-Host](#2-1-2-doca-host)
      - [2-1-3. ポートのモードと SR-IOV（ファームウェアの設定）](#2-1-3-ポートのモードと-sr-iovファームウェアの設定)
      - [2-1-4. 起動の後もリンクを上げておく](#2-1-4-起動の後もリンクを上げておく)
    - [2-2. PCIe](#2-2-pcie)
      - [2-2-1. ACS (Access Control Services)](#2-2-1-acs-access-control-services)
      - [2-2-2. IOMMU](#2-2-2-iommu)
    - [2-3. GPU のカーネルの層](#2-3-gpu-のカーネルの層)
      - [2-3-1. nvidia-peermem と、DKMS 版のドライバ](#2-3-1-nvidia-peermem-とdkms-版のドライバ)
      - [2-3-2. dmabuf の前提](#2-3-2-dmabuf-の前提)
      - [2-3-3. Persistence と、ドライバを入れた後の作業](#2-3-3-persistence-とドライバを入れた後の作業)
      - [2-3-4. GPU BAR1 Size](#2-3-4-gpu-bar1-size)
      - [2-3-5. root 以外で使う設定（Running without Root Privileges）](#2-3-5-root-以外で使う設定running-without-root-privileges)
    - [2-4. SR-IOV の VF](#2-4-sr-iov-の-vf)
      - [2-4-1. VFの作成](#2-4-1-vfの作成)
      - [2-4-2. VF 作成の再起動後の永続化](#2-4-2-vf-作成の再起動後の永続化)
    - [2-5. 再起動の後にやり直す設定（揮発性設定の一覧）](#2-5-再起動の後にやり直す設定揮発性設定の一覧)
  - [3. クラスタのセットアップ](#3-クラスタのセットアップ-1)
    - [3-1. Pod に VF を割り当てるための準備](#3-1-pod-に-vf-を割り当てるための準備)
      - [3-1-1. DRANET のインストール](#3-1-1-dranet-のインストール-1)
      - [3-1-2. DeviceClass の作成](#3-1-2-deviceclass-の作成-1)
    - [3-2. VF に IP を付けるための準備](#3-2-vf-に-ip-を付けるための準備)
      - [3-2-1. whereabouts のインストール](#3-2-1-whereabouts-のインストール-1)
    - [3-3. gpu-direct-comm のインストール](#3-3-gpu-direct-comm-のインストール-1)
      - [3-3-1. cert-manager のインストール](#3-3-1-cert-manager-のインストール-1)
      - [3-3-2. gpu-direct-comm CRD のインストール](#3-3-2-gpu-direct-comm-crd-のインストール-1)
      - [3-3-3. イメージ用レジストリの準備](#3-3-3-イメージ用レジストリの準備)
      - [3-3-4. gpu-direct-comm controller manager のデプロイ](#3-3-4-gpu-direct-comm-controller-manager-のデプロイ)
      - [3-3-5. webhook-whereabouts-numanetwork のビルドとデプロイ](#3-3-5-webhook-whereabouts-numanetwork-のビルドとデプロイ)
      - [3-3-6. DRANET の BYODP webhook 連携設定](#3-3-6-dranet-の-byodp-webhook-連携設定)
      - [3-3-7. CoreDNS etcd バックエンドのセットアップ](#3-3-7-coredns-etcd-バックエンドのセットアップ)
  - [4. スクリプト](#4-スクリプト-1)
    - [4-1. 構築スクリプト（試作）](#4-1-構築スクリプト試作)
    - [4-2. 確認スクリプト](#4-2-確認スクリプト)
- [補足](#補足)

## ローカルクラスタ

controller とその依存関係を k3d クラスタ上で動かす場合。これが標準的な開発ワークフローです。

### 0. 必要なツール

- Go 1.25+
- Docker
- [k3d](https://k3d.io/)
- kubectl（k3d の Kubernetes バージョンに一致するもの）
- [Numaflow](https://numaflow.numaproj.io/)
- [DRANET](https://github.com/kubernetes-sigs/dranet)
- [cert-manager](https://cert-manager.io/)
- [whereabouts](https://github.com/k8snetworkingplumbingwg/whereabouts)

### 1. 前提環境（クラスタ + Numaflow）

#### 1-1. k3d クラスタの作成

リポジトリルートの設定ファイルを使ってクラスタを作成します。

```bash
k3d cluster create --config k3d-config.yaml
```

このコマンドは以下を行います。

1. k3d クラスタ（Docker コンテナ内で動く k3s）を作成する
2. クラスタを `k3d-numaflow-cluster` として `~/.kube/config` に登録する
3. `current-context` を自動的に `k3d-numaflow-cluster` に切り替える（`k3d-config.yaml` の `switchCurrentContext: true` による）

これ以降、すべての `kubectl` コマンドは `127.0.0.1:6443`（Docker コンテナからホストへポートフォワードされた k3s API server）経由で k3d クラスタに対して実行されます。

context が正しく設定されているか確認できます。

```bash
kubectl config current-context
# 期待値: k3d-numaflow-cluster
```

#### 1-2. Numaflow のインストール

Numaflow は公開リリースマニフェストからインストールします。Numaflow 自体を開発する場合を除き、自分でビルドする必要はありません（ビルドする場合は下記のオプション手順を参照）。

```bash
kubectl create namespace numaflow-system
kubectl apply -n numaflow-system -f https://raw.githubusercontent.com/numaproj/numaflow/stable/config/install.yaml
```

前のステップで `~/.kube/config` の `current-context` を `k3d-numaflow-cluster` に設定済みのため、この `kubectl apply` は k3d クラスタの API server に対して実行されます — つまり Numaflow はホスト側ではなく k3d クラスタ内にデプロイされます。特定バージョンに合わせたい場合は `stable` の代わりに具体的なリリースタグを指定してください（例: `.../numaflow/v1.7.1/config/install.yaml`）。

インストール後、Numaflow の各コンポーネントが起動していることを確認してください。

```bash
kubectl get pods -n numaflow-system
# 期待値: numaflow-controller, numaflow-server, numaflow-dex-server — すべて Running
```

> `config/install.yaml` には `numaflow-webhook`（Pipeline / InterStepBufferService のimmutableフィールドを検証する Numaflow 自身の validating webhook）は含まれません — 別配布です。これはオプションで、gpu-direct-comm 自身の webhook はこれに依存しません。併せてインストールする場合は以下を実行してください。
>
> ```bash
> kubectl apply -n numaflow-system -f https://raw.githubusercontent.com/numaproj/numaflow/stable/config/validating-webhook-install.yaml
> kubectl get pods -n numaflow-system -l app.kubernetes.io/name=numaflow-webhook
> # 期待値: numaflow-webhook — Running
> ```

> **オプション: Numaflow をソースからビルドする。** Numaflow 自体を開発する場合（例: 本リポジトリの webhook に対して未リリースの変更を検証する場合）のみ必要です。[numaflow リポジトリ](https://github.com/numaproj/numaflow) をクローンして以下を実行してください。
>
> ```bash
> cd /path/to/numaflow
> IMAGE_NAMESPACE=<your-registry> VERSION=latest make start
> ```
>
> このコマンドは Numaflow のコンテナイメージをビルドし、クラスタにインストールします（この場合も `current-context` により対象は `k3d-numaflow-cluster` になります）— 上記の `kubectl apply` の代わりに使用します。Numaflow のビルド環境全体（Go、Rust、protoc 等）のセットアップについては、[Numaflow Development](https://numaflow.numaproj.io/development/development/) ドキュメントを参照してください。

#### 1-3. InterStepBufferService (ISBSvc) の作成

Numaflow の Pipeline は、Vertex 間のメッセージバッファリングに ISBSvc を必要とします。Pipeline は `spec.interStepBufferServiceName` を省略すると `default` という名前の ISBSvc を使用します。ここで作成しておかないと、Pipeline が `isbsvc default not found` で失敗します。

```bash
kubectl apply -f config/testdata/isbsvc.yaml
```

JetStream の Pod が起動するまで待機します：

```bash
kubectl wait pod -n default -l numaflow.numaproj.io/isbsvc-name=default --for=condition=Ready --timeout=120s
```

確認：

```bash
kubectl get isbsvc
# 期待値: default — Running
```

> これは `version: "latest"` で永続ストレージを持たない最小構成の ISBSvc です — Pod 再起動時にデータは失われます。ローカル開発にはこれで十分です。ベアメタルクラスタでは `numaflow-dra-ansible` が JetStream バージョンを固定し PersistentVolume を使用する本番向け ISBSvc をデプロイします。

### 2. ワーカーノードのセットアップ

DRANET が Pod に渡せるインタフェースを，各ノードに用意する．ローカルクラスタのノードは k3d のノードのコンテナで，[ベアメタルクラスタ](#ベアメタルクラスタ)の SR-IOV の VF の代わりに，dummy インタフェースを使う．

#### 2-1. dummy インターフェースの作成

本番環境では SR-IOV VF（物理 NIC の仮想分割）が GPU 間直接通信用の Secondary NIC として使われます。ローカル k3d クラスタには SR-IOV ハードウェアがないため、Linux の **dummy インターフェース** を実 NIC の代役として使用します。DRANET 自身の upstream E2E テストも同じ手法を採用しています。

k3d は各 Kubernetes ノードを Docker コンテナとして実行します。まずノードコンテナが稼働していることを確認します:

```bash
docker ps --filter "name=k3d-numaflow-cluster" --format "{{.Names}}"
# 期待値: k3d-numaflow-cluster-server-0, -agent-0, -agent-1
```

各ノードコンテナ内に `dummy0` インターフェースを作成し、有効化します:

```bash
for node in k3d-numaflow-cluster-server-0 k3d-numaflow-cluster-agent-0 k3d-numaflow-cluster-agent-1; do
  docker exec "$node" sh -c "ip link show dummy0 >/dev/null 2>&1 || (ip link add dummy0 type dummy && ip link set up dev dummy0)"
done
```

- `ip link add dummy0 type dummy` — `dummy0` という名前の仮想ネットワークインターフェースを作成します。
- `ip link set up dev dummy0` — インターフェースを UP（有効）にし、DRANET が検出できるようにします。

次のステップで DRANET をインストールすると、各ノードで `dummy0` が自動検出され、Kubernetes の **ResourceSlice** オブジェクトとしてデバイスが公開されます。

### 3. クラスタのセットアップ

各 Vertex の Pod にインタフェースを付け，IP を付けるための部品を入れる．

> この章では，まだどの Pod にもインタフェースを付けない．ここで入れる部品は，Pipeline をデプロイしたときに働く．gpu-direct-comm の webhook が，Pipeline の Vertex に，`NumaNetwork` の `ResourceClaimTemplate`（コントローラが作る）を書き足す．Kubernetes がそこから Vertex の Pod ごとに `ResourceClaim` を作り，DRANET がインタフェースを Pod に付ける．IP は，DRANET が `webhook-whereabouts-numanetwork` に問い合わせ，webhook が whereabouts で割り当てる．

#### 3-1. Pod にインタフェースを割り当てるための準備

DRANET が各ノードのインタフェースを `ResourceSlice` として公開し，DeviceClass が，そのうちどれを Pod が要求できるかを Kubernetes に伝える．

##### 3-1-1. DRANET のインストール

DRANET は NIC を `ResourceSlice` オブジェクトとして公開し、Pod にアタッチする DRA（Dynamic Resource Allocation）driver です。

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes-sigs/dranet/refs/heads/main/install.yaml
kubectl -n kube-system rollout status ds/dranet --timeout=120s
```

DRANET がインストールされたことの確認として，デバイスを公開しているか確認します。

```bash
kubectl get resourceslice
```

何も返らない場合、k3s の DRA feature gate が有効になっていない可能性があります。k3s v1.34.x では `DynamicResourceAllocation` が既定で beta 有効ですが、それでも出力が無い場合は `k3d-config.yaml` に feature gate を明示的に追加してクラスタを再作成してください。
　s
```yaml
options:
  k3s:
    extraArgs:
      - arg: "--feature-gates=DynamicResourceAllocation=true"
        nodeFilters: ["server:*", "agent:*"]
```

##### 3-1-2. DeviceClass の作成

`DeviceClass` は、DRANET が公開したどのデバイスが割当対象かを Kubernetes に伝えます。`NumaNetwork.spec.refDeviceClass.name` はこのオブジェクトを参照する必要があります。ローカルクラスタでは `dummy` タイプのインターフェースのみにフィルタする DeviceClass を使用します:

```bash
kubectl apply -f config/testdata/e2e_deviceclass_dranet_local.yaml
```

DeviceClass が作成されたことを確認します:

```bash
kubectl get deviceclass dranet-e2e-local
# 期待値: AGE 付きで DeviceClass が表示される
```

#### 3-2. インタフェースに IP を付けるための準備

whereabouts は，`NumaNetwork` の `ipRange` から IP を割り当てる IPAM である．これを DRANET とつなぐ部品は，gpu-direct-comm の CRD が要るので，3-3 で入れる（[3-3-4. webhook-whereabouts-numanetwork](#3-3-4-webhook-whereabouts-numanetwork-のビルドとデプロイ) と [3-3-5. DRANET の BYODP webhook 連携設定](#3-3-5-dranet-の-byodp-webhook-連携設定)）．

##### 3-2-1. whereabouts のインストール

whereabouts は、`webhook-whereabouts-numanetwork` が `NumaNetwork.spec.refResourceClaimDranet.ipRange` から IP を割り当てるために exec する CNI IPAM プラグインです。その DaemonSet はノードごとに flat な設定ファイル（`/etc/cni/net.d/whereabouts.d/whereabouts.conf`。IPPool CRD と通信するための kubeconfig を含む）も生成し、`webhook-whereabouts-numanetwork` はこれに依存します — webhook をデプロイする前にインストールしてください。

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes-sigs/dranet/main/tests/manifests/whereabouts_upstream.yaml
kubectl -n kube-system rollout status ds/whereabouts --timeout=120s
```

whereabouts が各ノードに設定ファイルを書き込んだことを確認します。この DaemonSet は自身のコンテナ内でホストの `/etc/cni/net.d` を `/host/etc/cni/net.d` としてマウントしているため、`kubectl exec` でこの Pod に入ればホスト側のファイルを直接読めます — この方法はローカルクラスタ・ベアメタルクラスタで全く同じコマンドが使え、ノードへの SSH 鍵や sudo 権限にも依存しません。

```bash
kubectl -n kube-system exec ds/whereabouts -- cat /host/etc/cni/net.d/whereabouts.d/whereabouts.conf
# 期待値: "kubeconfig" フィールドを含む JSON
```

```bash
kubectl -n kube-system get ds whereabouts
# 期待値: DaemonSet がすべてのスケジュール可能ノードで `READY`
```


#### 3-3. gpu-direct-comm のインストール

3-3-2〜3-3-6 は，本リポジトリのソースコードからビルドしたコンポーネントを入れる．3-3-1 は，controller manager の webhook が要る cert-manager を入れる．

##### 3-3-1. cert-manager のインストール

gpu-direct-comm の controller manager の webhook（`internal/webhook/v1alpha1`）は cert-manager が管理する TLS 証明書を必要とします（`config/default/kustomization.yaml` は `../certmanager` を含む）。

```bash
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.20.2/cert-manager.yaml
kubectl -n cert-manager wait --for=condition=Available --timeout=120s deployment --all
```

cert-manager の全 Pod が起動していることを確認します。

```bash
kubectl get pods -n cert-manager
# 期待値: cert-manager, cert-manager-cainjector, cert-manager-webhook — すべて Running
```

##### 3-3-2. gpu-direct-comm CRD のインストール

```bash
make install
```

これは `kustomize build config/crd | kubectl apply -f -` を実行し、`NumaNetwork` CRD を登録します。この CRD は gpu-direct-comm が独自に定義したもので、Numaflow 上流の `config/install.yaml` には含まれません。

CRD が登録されたことを確認します。

```bash
kubectl get crd numanetworks.numaflow.numaproj.io
# 期待値: CREATED AT タイムスタンプ付きで CRD が表示される
```

##### 3-3-3. gpu-direct-comm controller manager のデプロイ

```bash
make docker-build IMG=controller:latest
k3d image import controller:latest -c numaflow-cluster
make deploy IMG=controller:latest
kubectl -n gpu-direct-comm-system rollout status deployment/gpu-direct-comm-controller-manager --timeout=120s
```

controller manager の Pod が Ready であることを確認します。

```bash
kubectl get pods -n gpu-direct-comm-system
# 期待値: gpu-direct-comm-controller-manager-... — Running, READY 1/1
```

##### 3-3-4. webhook-whereabouts-numanetwork のビルドとデプロイ

`webhook-whereabouts-numanetwork` は本リポジトリに実装された dranet BYODP（Bring Your Own DRANET Provider）用のカスタム webhook です（`cmd/webhook-whereabouts-numanetwork`、`internal/ipam`）。`NumaNetwork` の `ipRange` を解決し、`whereabouts` を exec して IP を割り当てます。

```bash
make docker-build-webhook-nn WEBHOOK_NN_IMG=webhook-whereabouts-numanetwork:latest
k3d image import webhook-whereabouts-numanetwork:latest -c numaflow-cluster
make ensure-webhook-nn-kustomization  # config/webhook-whereabouts-numanetwork/kustomization.yaml を作る（git には入っていない）
kubectl apply -k config/webhook-whereabouts-numanetwork/
kubectl -n kube-system rollout status ds/webhook-whereabouts-numanetwork --timeout=60s
```

webhook の Pod が Ready であることを確認します。`READY 1/1` は readinessProbe が
既に `/health` の応答を確認済みであることを意味するため、別途 health チェックは不要です。

```bash
kubectl -n kube-system get pods -l app=webhook-whereabouts-numanetwork
# 期待値: ノードごとに 1 Pod — すべて Running, READY 1/1
```

##### 3-3-5. DRANET の BYODP webhook 連携設定

このステップでは DRANET が IPAM を `webhook-whereabouts-numanetwork`（本プロジェクトで構築した webhook）に委譲するよう設定します。パッチは 3 種類の変更を行います:

- **Webhook 引数（常に必要）**: `--profile-provider=webhook` と `--webhook-url` は、NIC 割り当て時に DRANET が webhook を呼び出して IP を割り当てるための設定です。gpu-direct-comm を使用するすべての環境で恒久的に必要です。
- **dnsPolicy（常に必要）**: DRANET は `hostNetwork: true` で動作するため、デフォルトの `dnsPolicy: Default` ではホストの DNS リゾルバが使われ、クラスタ内 Service の `.svc` 名を解決できません。`ClusterFirstWithHostNet` でクラスタ DNS を使用させます。
- **イメージ差し替え（一時的）**: この記述時点で、公式の `registry.k8s.io/networking/dranet:stable` タグは `v1.3.0`（2026-05-28 リリース）からビルドされており、BYODP webhook 機能（[dranet PR #223](https://github.com/kubernetes-sigs/dranet/pull/223) で 2026-06-10 にマージ）より前のものです。公式リリースに含まれるまでは CI ビルドイメージを使用します:

```bash
docker pull gcr.io/k8s-staging-networking/dranet:v1.3.0-29-g1b7c7e5
k3d image import gcr.io/k8s-staging-networking/dranet:v1.3.0-29-g1b7c7e5 -c numaflow-cluster
```

> 将来この固定タグを再利用する前に、公式リリースに BYODP が含まれたか確認してください: `crane ls registry.k8s.io/networking/dranet` を実行し、[dranet リリースページ](https://github.com/kubernetes-sigs/dranet/releases)で PR #223 以降のバージョンを確認してください。存在する場合は、上記の `docker pull`/`k3d image import` をスキップし、公式の `stable` タグを使用してください。

パッチを適用します:

```bash
kubectl -n kube-system patch ds dranet --type=json -p='[
  {"op":"replace","path":"/spec/template/spec/containers/0/image","value":"gcr.io/k8s-staging-networking/dranet:v1.3.0-29-g1b7c7e5"},
  {"op":"replace","path":"/spec/template/spec/dnsPolicy","value":"ClusterFirstWithHostNet"},
  {"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--profile-provider=webhook"},
  {"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--webhook-url=http://webhook-whereabouts-numanetwork.kube-system.svc:8443"}
]'
kubectl -n kube-system rollout status ds/dranet --timeout=90s
```

> dranet は `--webhook-url` の `/health` エンドポイントに起動時に到達できない場合、即座にクラッシュします（`Fatal`）。このため、このステップの*前に* `webhook-whereabouts-numanetwork` がデプロイ済みで `READY` でなければなりません — dranet を先に webhook モードに切り替え、その後に webhook をデプロイすると、crash-loop になります。

##### 3-3-6. CoreDNS etcd バックエンドのセットアップ

CoreDNS の [etcd プラグイン](https://coredns.io/plugins/etcd/) を使用して、`vertexdomain.local` ゾーンの名前解決を提供します。このステップでは以下の 2 つをデプロイします：

- **専用 etcd** — vertexDomainManager（後続マイルストーン）が DNS レコードを書き込むバックエンド。Kubernetes API server 用の etcd とは独立したインスタンス
- **CoreDNS カスタム設定** — 既存 CoreDNS に `vertexdomain.local` ゾーンのサーバブロックを追加する `coredns-custom` ConfigMap

> **設計背景**: Kubernetes API server 用の etcd は共用しません。API server の etcd は kube-apiserver だけが直接アクセスする設計であり、データ形式も異なります（SkyDNS 互換 JSON vs Kubernetes リソースの protobuf）。CoreDNS のサーバブロックはゾーンごとに独立しているため、`vertexdomain.local` ゾーンの障害は既存の `.cluster.local` 名前解決に影響しません。詳細は ADR-002 を参照してください。

kustomize で etcd と CoreDNS 設定をまとめてデプロイします：

```bash
kubectl apply -k config/coredns-etcd/local/
kubectl -n kube-system wait --for=condition=Ready pod/etcd-coredns-0 --timeout=60s
```

設定を反映するため CoreDNS を再起動します：

```bash
kubectl -n kube-system rollout restart deployment/coredns
kubectl -n kube-system rollout status deployment/coredns --timeout=60s
```

etcd が正常であること、CoreDNS が `vertexdomain.local` ゾーンを認識していることを確認します：

```bash
# etcd の正常性を確認
kubectl -n kube-system exec etcd-coredns-0 -- etcdctl endpoint health
# 期待値: 127.0.0.1:2379 is healthy: successfully committed proposal: took = ...

# 存在しないホスト名を引いて、ゾーンが認識されているか確認
# NXDOMAIN = ゾーンは認識されている（レコードが無いだけ）
# SERVFAIL = ゾーンが設定されていない
kubectl run dns-check --rm -i --restart=Never \
  --image=busybox:1.37 -- nslookup dummy.vertexdomain.local
# 期待値: ** server can't find ... NXDOMAIN
kubectl delete pod dns-check --ignore-not-found
```

> etcd → CoreDNS → Pod のデータパス全体の疎通確認（A レコード登録・名前解決・削除）は E2E テスト（`make test-e2e-full-local`）でカバーしています。

> これは `emptyDir` ストレージを使用する単一インスタンスの etcd です — Pod 再起動時にデータは失われます。開発段階ではこれで問題ありません：vertexDomainManager は Pod の状態を reconcile し、起動時に DNS レコードを再作成します。本番環境向けの HA 構成は MVP のスコープ外です。

> **Service CIDR に関する注意**: `etcd-coredns` Service には固定 ClusterIP（`10.43.200.53`）を設定しています。CoreDNS は `dnsPolicy: Default`（ノード DNS）で動作するため、クラスタ内 Service 名では etcd に接続できず、IP アドレスを直接指定する必要があるためです。ローカルクラスタ（k3s）は `config/coredns-etcd/local/` を使用し、このデフォルト値がそのまま適用されます。ベアメタルクラスタ（kubeadm）は `config/coredns-etcd/baremetal/` を使用し、`patch-clusterip.yaml` で環境の Service CIDR に合わせた ClusterIP に差し替えます。

### 4. スクリプト

#### 4-1. 確認スクリプト

全チェックを一括実行して、環境が完全に動作していることを確認します:

```bash
make verify-setup
# または: ./hack/verify-setup.sh
```

個別に確認したい場合は、以下のコマンドを手動で実行してください:

```bash
# k3d クラスタ context
kubectl config current-context
# 期待値: k3d-numaflow-cluster

# Numaflow コンポーネント
kubectl get pods -n numaflow-system
# 期待値: numaflow-controller, numaflow-server, numaflow-dex-server — すべて Running（オプションの validating webhook を入れた場合は numaflow-webhook も）

# ISBSvc
kubectl get isbsvc
# 期待値: default — Running

# DRANET デバイス
kubectl get resourceslice
# 期待値: 1 つ以上の ResourceSlice オブジェクト

# DeviceClass
kubectl get deviceclass dranet-e2e-local
# 期待値: AGE 付きで DeviceClass が表示される

# whereabouts のノード設定ファイル
kubectl -n kube-system exec ds/whereabouts -- cat /host/etc/cni/net.d/whereabouts.d/whereabouts.conf
# 期待値: "kubeconfig" フィールドを含む JSON

# cert-manager
kubectl get pods -n cert-manager
# 期待値: cert-manager, cert-manager-cainjector, cert-manager-webhook — すべて Running

# gpu-direct-comm CRD
kubectl get crd numanetworks.numaflow.numaproj.io
# 期待値: CREATED AT タイムスタンプ付きで CRD が表示される

# gpu-direct-comm controller manager
kubectl get pods -n gpu-direct-comm-system
# 期待値: gpu-direct-comm-controller-manager-... — Running, READY 1/1

# DaemonSet（DRANET + whereabouts + webhook-whereabouts-numanetwork）
kubectl -n kube-system get ds whereabouts dranet webhook-whereabouts-numanetwork
# 期待値: 全 DaemonSet が全ノードで READY

# DRANET BYODP webhook 連携（--profile-provider=webhook が設定されていること）
kubectl -n kube-system get ds dranet -o jsonpath='{.spec.template.spec.containers[0].args}'
# 期待値: --profile-provider=webhook と --webhook-url=... を含む

# CoreDNS etcd バックエンド
kubectl -n kube-system exec etcd-coredns-0 -- etcdctl endpoint health
# 期待値: 127.0.0.1:2379 is healthy
kubectl run dns-check --rm -i --restart=Never \
  --image=busybox:1.37 -- nslookup dummy.vertexdomain.local
# 期待値: NXDOMAIN（ゾーンは認識されている）
kubectl delete pod dns-check --ignore-not-found
```

すべてのチェックが通ったら、統合 E2E テストの実施が可能です:

```bash
make test-e2e-full-local
# または: ./hack/e2e-full-flow.sh --env local
```

詳細は [CONTRIBUTING.ja.md](../CONTRIBUTING.ja.md#ローカルクラスタ) を参照してください。

---

## ベアメタルクラスタ

実 NVIDIA GPU および SR-IOV VF ハードウェアを使用するマルチノードベアメタルクラスタで controller を動かす場合。

### 0. 前提条件

#### 0-1. ハードウェア前提条件

各ワーカーノードには以下のハードウェアが搭載されている必要があります。

##### 0-1-1. GPU

- NVIDIA GPU（DRA driver 対応のもの — `numaflow-dra-ansible` の `dra-driver-nvidia-gpu` ロールでセットアップ）
- CUDA 12.2 以上（GDAKI で GPU が NIC の doorbell を鳴らす PTX 命令 `st.mmio` の条件．GPU のアーキテクチャは問わない．BlueFlame の経路だけは Hopper 以降が要るが，それより前の GPU は通常の doorbell に自動で切り替わる）

##### 0-1-2. d-plane NIC

データプレーン（d-plane）には、以下の要件を満たす NIC が各ワーカーノードに接続されている必要があります。

| 要件 | 説明 |
|------|------|
| RDMA 対応 | NIC がハードウェアレベルで RDMA verbs をサポートしていること。GPU Direct RDMA ではデバイス間の直接通信を行うため、RDMA 非対応の NIC では機能しない |
| SR-IOV 対応 | SR-IOV の Virtual Function（VF）を作成できること。DRANET は VF を `ResourceSlice` として公開し、DRA 経由で Pod に割り当てる |
| GPUDirect RDMA 対応（GPU Direct RDMA を使用する場合） | NIC の peer memory 経由で GPU メモリに直接アクセスできること。GPU と NIC が同一 PCIe スイッチ配下（PIX トポロジー）に配置されていることが性能上望ましい |

**検証実績のある NIC：**

| ベンダー | NIC | ドライバ | RDMA プロトコル | 備考 |
|---------|-----|---------|---------------|------|
| NVIDIA/Mellanox | ConnectX-6 以降 | `mlx5_core`（OFED） | RoCE v2（Ethernet 接続時）/ ネイティブ IB RDMA（InfiniBand 接続時） | GPUDirect RDMA の検証実績あり。VPI カードはポートモードの切り替えが必要な場合あり（[2-1-3. ポートのモードと SR-IOV（ファームウェアの設定）](#2-1-3-ポートのモードと-sr-iovファームウェアの設定) 参照） |
| Intel | E810 | `ice` + `irdma` | RoCE v2 | GPUDirect RDMA の対応は限定的 |

> **Note（GDAKI のための NIC の世代）**: 無印の ConnectX-6（MT4123 / fw 20.x）と NVIDIA L4 の組み合わせで，GDAKI（GPU が NIC を直接動かす送受信）が動くことを確かめた．NVIDIA 公式は "NVIDIA **recommends** using ConnectX-6 Dx or later adapters"（**推奨**）であり，"requires" とは書いていない．「ConnectX-6 Dx 以降 + firmware 22.36.1010 以降が必須」とする二次情報もあるが，この firmware の要件は，一次情報では ConnectX を Ethernet モードで使う場合のもので，RDMA 上の GDAKI の要件ではない．

> ポートモードはスイッチの種類と一致させる必要があります（Ethernet スイッチ → Ethernet モード / RoCE v2、InfiniBand スイッチ → InfiniBand モード / ネイティブ IB RDMA）。詳細は [2-1-3. ポートのモードと SR-IOV（ファームウェアの設定）](#2-1-3-ポートのモードと-sr-iovファームウェアの設定) を参照してください。

##### 0-1-3. GPU と NIC のトポロジ

GPU と NIC が PCIe で接続されていること。最適なトポロジは PIX（同一 PCIe スイッチ配下）または PXB（同一 PCIe ブリッジ配下）。

**GDAKI（GPU が NIC を直接動かす送受信）ではこの確認が前提検査になる**。GPU が NIC の doorbell を鳴らす動作は、GPU を起点・NIC を終点とする **PCIe P2P の MMIO write**（GPU のメモリを NIC が読み書きする GPUDirect RDMA とは**向きが逆**）。両者が `PHB`/`NODE`/`SYS` を跨ぐ配置だと、この書き込みが届かないプラットフォームがある。しかも doorbell は **posted write（完了応答を待たない書き込み）**なので、届かなくてもエラーが出ない。

> 出典: [GPUNetIO Installation and Setup (3.4.0)](https://networking-docs.nvidia.com/doca/archive/3-4-0/gpunetio-installation-and-setup) — "System Requirements" / "Hardware Topology Verification"

```bash
nvidia-smi topo -m
```

出力は2つの部分で構成される:

1. **トポロジマトリクス**: GPU と NIC 間の接続関係（`PIX`/`PXB`/`NODE`/`SYS`）
2. **NIC Legend**: マトリクスに表示される NIC ラベル（`NIC0`, `NIC1`, ...）と IB デバイス名（`mlx5_X`）の対応

`mlx5_X` は **RDMA サブシステム上のデバイス名**（IB デバイス名）で、`/sys/class/infiniband/` 以下に登録される。OS のネットワークインタフェース名（`ens17f0np0` 等）とは別の命名空間。

- `mlx5` = ドライバ名（ConnectX-5 以降は全て `mlx5_core`）
- `_0`, `_1`, ... = ドライバが検出順に付与するインデックス

1つの物理 NIC ポートに対して両方の名前が存在する:

- **OS インタフェース名** (`ens17f0np0`) → IP 通信で使う（`ip addr`, `ping` 等）
- **IB デバイス名** (`mlx5_0`) → RDMA 操作で使う（`ibv_post_send` など）

Ethernet モード（RoCE）でも RDMA は InfiniBand サブシステム経由で動作するため，RDMA のアプリケーションには IB デバイス名を渡す．

```
NIC Legend:
  NIC0: mlx5_0
  NIC1: mlx5_1
  NIC2: mlx5_2
  ...
```

NIC Legend からわかるのは IB デバイス名だけで、PCIe アドレス・PF/VF の区別・OS インタフェース名はわからない。以下のコマンドで特定する:

```bash
# IB デバイス名から PCIe アドレス・OS インタフェース名・PF/VF を一括で確認
for ib in /sys/class/infiniband/mlx5_*; do
  dev=$(basename "$ib")
  net=$(ls "$ib/device/net/" 2>/dev/null | head -1)
  bdf=$(basename "$(readlink "$ib/device")")
  type=$(lspci -s "$bdf" 2>/dev/null | grep -q "Virtual Function" && echo "VF" || echo "PF")
  echo "$dev -> $net (PCIe: $bdf, $type)"
done
# 出力例:
#   mlx5_0 -> ens17f0np0 (PCIe: 0000:17:00.0, PF)
#   mlx5_2 -> ens17f0v0  (PCIe: 0000:17:00.2, VF)

# 各 IB デバイスのポート状態・リンクタイプの確認
ibstat
```

期待: GPU と ConnectX NIC の間が `PIX` または `PXB`。`NODE` や `SYS` でも動作するが性能は低下する。`ibstat` は 2-1-2 の DOCA-Host を入れた後に使える．

#### 0-2. 必要なツール

- Ansible control node（`ansible-core` >= 2.16）— [numaflow-dra-ansible](https://github.com/compsysg/numaflow-dra-ansible) の実行に使用
- 各管理対象ノードへの SSH アクセス
- kubectl（クラスタの Kubernetes バージョンに一致するもの — numaflow-dra-ansible の `vars-stg.yml` を参照）
- Docker（controller / webhook イメージのビルド用）
- 全クラスタノードから到達可能なコンテナレジストリ（ベアメタルでは `k3d image import` が使えないため）
- [DRANET](https://github.com/kubernetes-sigs/dranet)、[cert-manager](https://cert-manager.io/)、[whereabouts](https://github.com/k8snetworkingplumbingwg/whereabouts) — 以下の gpu-direct-comm 固有のセットアップ手順でインストールする（ansible playbookではインストールされない）

### 1. 前提環境（クラスタ・GPU・DRA・Numaflow）

クラスタ構築、NVIDIA GPU ドライバ／ツールキット、GPU 用 DRA driver の有効化、Numaflow のインストールは [numaflow-dra-ansible](https://github.com/compsysg/numaflow-dra-ansible)（本ワークスペースでは `~/project/numaflow-dra-ansible`）に一任します。まず同リポジトリの README に従って inventory（`inventory/stg.yml`。`inventory/inventory.yml.template` からコピー）を設定し、その上でルート playbook を実行してください。

```bash
cd ~/project/numaflow-dra-ansible
ansible-playbook -i inventory/stg.yml -e @vars-stg.yml site-stg-dci-poc.yml
```

この playbook は以下を順にインストールします（`site-stg-dci-poc.yml` 参照）。

1. Ubuntu の前提設定
2. kubeadm + Calico CNI による Kubernetes クラスタ構築（`playbooks/kubernetes-cluster.yml`）
3. NVIDIA GPU ドライバ + コンテナツールキット（`playbooks/nvidia-gpu-support.yml`）
4. DRA feature gate + NVIDIA GPU 用 DRA driver（`playbooks/dra-driver-nvidia-gpu.yml`）
5. Numaflow（`playbooks/numaflow.yml`）— `numaflow_install` ロールは `local-static-provisioner`、PersistentVolume（`pv-isbsvc1/2/3`）、および **ISBSvc**（`default`）もデプロイします。ローカルクラスタのエフェメラルな ISBSvc と異なり、JetStream バージョンを固定し PersistentVolume による永続ストレージを使用します
6. Numaflow 向け Prometheus 監視（`playbooks/monitor.yml`）

> この playbook は DRANET・whereabouts・gpu-direct-comm のコンポーネントを**インストールしません**。これらは次のセクションで、ローカルクラスタと同じ手順でセットアップします。

次に進む前に、各レイヤーを確認してください。

```bash
# 現在の context がベアメタルの API server を指しているか確認（ローカル k3d クラスタを誤って見ていないか）
kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}'
# 期待値: 実ノードの IP（例: https://<control-plane ノードの IP>:6443）— https://127.0.0.1:6443 ではないこと
# （127.0.0.1:6443 の場合、kubectl はローカル k3d クラスタを見ています。「1. ローカルクラスタ」を参照してください）

# Kubernetes クラスタ
kubectl get nodes
# 期待値: 全ノードが Ready

# NVIDIA GPU 用 DRA driver
kubectl get pods -n nvidia-dra-driver-gpu
# 期待値: nvidia-dra-driver-gpu-controller, nvidia-dra-driver-gpu-kubeletplugin — すべて Running
kubectl get deviceclass gpu.nvidia.com
# 期待値: DeviceClass が AGE 付きで表示される（ドライバの Helm Chart が作る。GPU の ResourceClaim が名前で指す）

# Numaflow コンポーネント
kubectl get pods -n numaflow-system
# 期待値: numaflow-controller, numaflow-server, numaflow-dex-server — すべて Running

# ISBSvc（numaflow_install ロールでデプロイ済み）
kubectl get isbsvc
# 期待値: default — Running

# Prometheus 監視
kubectl get pods -n monitoring
# 期待値: prometheus-k8s, prometheus-operator 等 — すべて Running
```

> ローカルクラスタのデフォルトのYAMLインストールと同様、ここでも `numaflow-webhook` は**期待値に含まれません**。`numaflow-dra-ansible`の`numaflow_install`ロールが適用するのは、ローカルクラスタがデフォルトで使うのと同じ`config/install.yaml`ベースマニフェストであり（[ローカルクラスタ > 1-2. Numaflow のインストール](#1-2-numaflow-のインストール)の注記を参照）、これには含まれません。これはオプション機能で、gpu-direct-comm自身のwebhookはこれに依存しませんが、ベアメタルでも確認したい場合は、ansible playbookがインストールしたのと同じNumaflowバージョン（`vars-stg.yml`の`numaflow_install.numaflow_version`を参照）に合わせて手動インストールしてください。
>
> ```bash
> kubectl apply -n numaflow-system -f https://raw.githubusercontent.com/numaproj/numaflow/<numaflow_version>/config/validating-webhook-install.yaml
> kubectl get pods -n numaflow-system -l app.kubernetes.io/name=numaflow-webhook
> # 期待値: numaflow-webhook — Running
> ```

### 2. ワーカーノードのセットアップ

この章は，GPU のある各ワーカーノードで行う．GPUDirect RDMA のために，NIC，GPU と NIC の間の PCIe の経路，GPU のドライバを整え，最後に DRANET が Pod に渡す SR-IOV の VF を作る．NIC のファームウェアや GPU のドライバを変える手順は再起動が要るので，VF（2-4）は，その再起動の後に作る．

#### 2-1. NIC

NIC のドライバとファームウェアを入れ，使うポートのリンクを整える．2-3-1 の DKMS 版のドライバは，ここで入れる DOCA-Host（MLNX_OFED）の RDMA のシンボルを使ってビルドされるので，2-1 を 2-3 より先に行う．

##### 2-1-1. RDMA 対応 NIC が認識されていることを確認する

ワーカーノードに SSH でログインし、Mellanox/NVIDIA NIC が PCI バス上で認識されていることを確認します：

```bash
lspci | grep -i mellanox
# 出力例:
#   6a:00.0 Infiniband controller: Mellanox Technologies MT28908 Family [ConnectX-6]
#   6a:00.1 Infiniband controller: Mellanox Technologies MT28908 Family [ConnectX-6]
```

出力がない場合、NIC が物理的に装着されていないか、ドライバがロードされていない可能性があります。

##### 2-1-2. DOCA-Host

DOCA SDK（`doca-all`）、MLNX_OFED ドライバ、ConnectX ファームウェアのインストール。
GPUNetIO を含む全ての DOCA アプリケーションの前提となる基盤レイヤー。2-1-3 で使う `mlxconfig` も，ここで入る．

> 出典: [DOCA-Host Installation and Upgrade (3.4.0)](https://networking-docs.nvidia.com/doca/archive/3-4-0/doca-host-installation-and-upgrade)

```bash
dpkg -l | grep doca-all
```

期待: `doca-all` がインストールされていること。インストールされていれば，この項の残りは飛ばしてよい．

**既存のバージョンを消す**（新規インストールまたはバージョンアップの前に、既存の DOCA/OFED パッケージをクリーンアップする。既にクリーンな環境であればスキップしてよい）:

```bash
for f in $( dpkg --list | grep -E 'doca|flexio|dpa-gdbserver|dpa-stats|dpa-resource-mgmt|dpaeumgmt|dpdk-community' | awk '{print $2}' ); do
  echo "$f"
  sudo apt remove --purge "$f" -y
done
sudo /usr/sbin/ofed_uninstall.sh --force
sudo apt-get autoremove
```

**インストールする**（NVIDIA のオンラインの apt リポジトリを登録して、インストールする。リポジトリの場所は、DOCA のバージョン（3.4.0）・OS・アーキテクチャで決まるので、ファイルを手で用意する必要はない。ノードからインターネットに出られる必要がある）:

```bash
# リポジトリの場所（例: .../3.4.0/ubuntu24.04/x86_64）
REPO="https://linux.mellanox.com/public/repo/doca/3.4.0/$(. /etc/os-release; echo "${ID}${VERSION_ID}")/$(uname -m)"

# リポジトリの署名の鍵を置き、鍵が NVIDIA DOCA Host のものかを確かめる
sudo install -d -m 755 /etc/apt/keyrings
curl -fsSL "${REPO}/doca_keyring.gpg" | sudo tee /etc/apt/keyrings/doca.gpg >/dev/null
gpg --show-keys /etc/apt/keyrings/doca.gpg
# 期待: 70454E6BF5D9C2D3B78709E8DC726C5E41B9CC50（NVIDIA DOCA Host）

# リポジトリの定義（apt がこの鍵で署名を確かめる）
echo "deb [signed-by=/etc/apt/keyrings/doca.gpg] ${REPO}/ ./" | sudo tee /etc/apt/sources.list.d/doca.list
sudo apt-get update

# DOCA SDK のインストール
sudo apt install -y doca-all

# ファームウェア更新
sudo apt install -y mlnx-fw-updater

# ドライバ再起動
sudo /etc/init.d/openibd restart
sudo mst restart
```

再確認:

```bash
dpkg -l | grep doca-all && echo "OK" || echo "FAIL"
```

> **NVIDIA の手順書との違い**: 出典の手順書は、[NVIDIA DOCA Downloads](https://developer.nvidia.com/doca-downloads) から OS ごとのリポジトリ定義ファイル（`.deb`）をダウンロードして `dpkg -i` する。この手順書は、同じ版のオンラインのリポジトリ（`https://linux.mellanox.com/public/repo/doca/3.4.0/`）を直接登録する。ファイルを手で用意しなくてよく、構築スクリプト（[4-1](#4-1-構築スクリプト試作)）で同じ手順を流せるためである。2026-12-02 に、`ubuntu22.04`・`ubuntu24.04` の `x86_64` に `doca-all`（3.4.0-085000）と `mlnx-fw-updater` があり、`InRelease` が上の鍵で署名されていることを確かめた。鍵は `https://linux.mellanox.com/public/repo/doca/public_keys/nvidia-doca-debian-gpg-public-key.gpg` と同じもの。
>
> 前に `.deb` で入れたノードでは、`.deb` が置いたリポジトリの定義が残っていると、同じリポジトリが 2 回登録される．`.deb` のパッケージ名には `doca` が入るので，上の「既存のバージョンを消す」で消えると考えているが，まだ確かめていない（`.deb` で入れたノードで `dpkg -S /etc/apt/sources.list.d/` を見て確かめる）．

##### 2-1-3. ポートのモードと SR-IOV（ファームウェアの設定）

ConnectX VPI カードのポートはデフォルトで **InfiniBand モード** になっています。必要なモードは NIC が接続されているケーブルやスイッチの種類によって決まります．リンクタイプが合っていないと RDMA 通信が確立できない．あわせて，VF を作れるように，ファームウェアで SR-IOV を有効にする．どちらも NIC のファームウェア（NVRAM）の設定で，反映にコールドリブートが要るので，1 回の `mlxconfig` でまとめて設定する．

| 接続先スイッチ | 必要なポートモード | RDMA プロトコル |
|--------------|------------------|---------------|
| InfiniBand スイッチ | InfiniBand（デフォルト） | ネイティブ IB RDMA |
| Ethernet スイッチ | Ethernet | RoCE v2 |

> 出典: [GPUNetIO Installation and Setup (3.4.0)](https://networking-docs.nvidia.com/doca/archive/3-4-0/gpunetio-installation-and-setup) — "NIC Configuration"

`mlxconfig` は，MST（Mellanox Software Tools）のデバイス名で NIC を指す．`mst status -v` で MST デバイス名が一覧表示され，`Net` 列で OS のインタフェース名との対応がわかる．デュアルポート NIC の場合、2つ表示される．ファームウェアの設定はカードごとなので，ポート 1 の MST デバイスを指定する:

```bash
sudo mst start
sudo mst status -v
# 出力例:
#   /dev/mst/mt4123_pciconf0      ← ポート1
#   /dev/mst/mt4123_pciconf0.1    ← ポート2
```

現在の設定を確認する:

```bash
sudo mlxconfig -d <MST_device> query | grep -E "LINK_TYPE|KEEP_ETH_LINK_UP|KEEP_IB_LINK_UP|SRIOV_EN|NUM_OF_VFS"
```

主な設定値:

| パラメータ | 意味 | 値 |
|---|---|---|
| `LINK_TYPE_P1` / `P2` | ポート1/2 の物理リンクタイプ | `1` = InfiniBand, `2` = Ethernet |
| `KEEP_ETH_LINK_UP_P1` / `P2` | Ethernet リンクを維持するか | `0` = 無効, `1` = 有効 |
| `KEEP_IB_LINK_UP_P1` / `P2` | InfiniBand リンクを維持するか | `0` = 無効, `1` = 有効 |
| `SRIOV_EN` | SR-IOV を使うか | `1` = 有効 |
| `NUM_OF_VFS` | 作れる VF の数の上限 | `8`（E2E テストには十分） |

`LINK_TYPE` でリンクの種類を決め、`KEEP_*_LINK_UP` で使用するトランスポート側のリンクを維持する。
使わない側は `0` にする。

Ethernet モードの場合の設定:

```bash
sudo mlxconfig -d <MST_device> --yes set \
  LINK_TYPE_P1=2 LINK_TYPE_P2=2 \
  KEEP_ETH_LINK_UP_P1=1 KEEP_ETH_LINK_UP_P2=1 \
  KEEP_IB_LINK_UP_P1=0 KEEP_IB_LINK_UP_P2=0 \
  SRIOV_EN=1 NUM_OF_VFS=8
```

InfiniBand モードの場合の設定:

```bash
sudo mlxconfig -d <MST_device> --yes set \
  LINK_TYPE_P1=1 LINK_TYPE_P2=1 \
  KEEP_ETH_LINK_UP_P1=0 KEEP_ETH_LINK_UP_P2=0 \
  KEEP_IB_LINK_UP_P1=1 KEEP_IB_LINK_UP_P2=1 \
  SRIOV_EN=1 NUM_OF_VFS=8
```

いずれの変更もコールドリブート（電源の完全な入れ直し）が必要:

```bash
sudo ipmitool power cycle
```

> **Note**: 2-2・2-3 にも再起動が要る手順がある．まとめて済ませてから，1 回だけ再起動してよい．

再起動の後に確認する:

```bash
lspci | grep -i mellanox
# 期待: "Ethernet controller"（Ethernet モードにした場合）

cat /sys/class/net/<PF>/device/sriov_totalvfs
# 期待: 8（NUM_OF_VFS の値）。ファイルがなければ，ファームウェアで SR-IOV が有効になっていない
```

##### 2-1-4. 起動の後もリンクを上げておく

**どの物理ポートにケーブルが接続されているかを確認します。** デュアルポートカードは 2 つの独立した PF を持ちます — リンクのあるポートを，2-4 で VF の作成に使います．

| ポートモード | 代表的なインターフェース名 | 確認場所 |
|------------|------------------------|---------|
| Ethernet | `enp<bus>s<slot>f<func>np<port>` | `/sys/class/net/` |
| InfiniBand | `ib0`, `ib1`（IPoIB） | `/sys/class/net/` |
| InfiniBand（RDMA デバイス） | `mlx5_0`, `mlx5_1` | `/sys/class/infiniband/` |

物理的にケーブルが接続されているポートを `ibstat` のポート状態で判断する:

```bash
ibstat
```

```
CA 'mlx5_0'
    ...
    Port 1:
        State: Active              ← ケーブル接続済み、リンク確立
        Physical state: LinkUp
CA 'mlx5_1'
    ...
    Port 1:
        State: Down                ← ケーブル未接続
        Physical state: Disabled
```

- **`State: Active` + `Physical state: LinkUp`** → 結線あり、リンク確立
- **`State: Down` + `Physical state: Polling`** → 結線なし（`ip link` は `UP` + `NO-CARRIER`）
- **`State: Down` + `Physical state: Disabled`** → netdev が管理的 down（`ip -br link show` のフラグに `UP` が無い＝まだ `ip link set up` していない）、または `LINK_TYPE`/`KEEP_ETH_LINK_UP` 設定不一致．前者はこの項の下の netplan，後者は [2-1-3](#2-1-3-ポートのモードと-sr-iovファームウェアの設定) で対処する

> **Note**: RoCE（`link_layer=Ethernet`）では IB ポートの `State` は対応する OS netdev の状態に従属する。netdev が管理的 down（`<BROADCAST,MULTICAST>` のみでフラグに `UP` が無い）だと、ケーブルの有無に関係なく `State: Down` / `Physical state: Disabled` になる。これは `<NO-CARRIER,...,UP>`（管理的 up だがケーブル未接続）とは別状態である。

リンクがあった方のポートのインタフェース名を覚えてください — 2-4 の VF の作成で使用します．

`LINK_TYPE` が正しく Ethernet でも、netdev が管理的 down のままだと RoCE ポートは `State: Down` になる（上の Note 参照）．一時的には次で up にできるが、再起動で失われる:

```bash
sudo ip link set <iface> up
```

恒久化は netplan で行う。まず現在の renderer を確認する:

```bash
systemctl is-active systemd-networkd NetworkManager
```

期待値
```
active   # systemd-network
inactive # NetworkManager
```

以下は **systemd-networkd が active**（NetworkManager は inactive）の前提。cloud-init 生成の `/etc/netplan/50-cloud-init.yaml` は MAC マッチでインタフェース名を固定しているが、**ここに現在の ConnectX PF の MAC が登録されていない（別 NIC の MAC で登録されている）と、ブート時に誰も up にせず Down のままになる**。cloud-init 管理ファイルは再生成で上書きされうるため、優先順位が後（数字が大きい）の**別ファイル**を新規作成する。

対象 PF の MAC を確認（PF/VF の判別は [0-1-3](#0-1-3-gpu-と-nic-のトポロジ) 参照。VF は SRIOV で動的生成され MAC がブート毎に変わるため恒久化対象にしない）:

```bash
for ib in /sys/class/infiniband/mlx5_*; do
  d=$(basename "$ib"); net=$(ls "$ib/device/net/" 2>/dev/null | head -1)
  echo "$d -> $net mac=$(cat /sys/class/net/$net/address 2>/dev/null)"
done
```

`99-roce-linkup.yaml` を作成する（IP は付与しない。VF への IP 付与は DRANET/whereabouts が担当するため、PF には振らない）:

> **Note**: 結線していない PF も書く．`optional: true` なので，起動のときにそのリンクを待たず，結線していない PF は up になるだけ（`ip link` では `NO-CARRIER`）である．構築スクリプト（[4-1](#4-1-構築スクリプト試作)）は，ノードにあるすべての PF（VF を除く）を，名前の順に `roce-pf0`・`roce-pf1` として書く

```bash
cat <<'EOF' | sudo tee /etc/netplan/99-roce-linkup.yaml
network:
  version: 2
  ethernets:
    roce-pf0:
      match:
        macaddress: "<PF0 の MAC>"
      set-name: "<PF0 の iface 名（例: enp4s0f0np0）>"
      optional: true
    roce-pf1:
      match:
        macaddress: "<PF1 の MAC>"
      set-name: "<PF1 の iface 名（例: enp4s0f1np1）>"
      optional: true
EOF
sudo chmod 600 /etc/netplan/99-roce-linkup.yaml
sudo netplan apply
```

> **Note**: `netplan apply` が `Cannot find unique matching interface for <名前>` のような警告を出すことがある．これは `50-cloud-init.yaml` が，今はない NIC の MAC と名前で登録しているポートについての警告で，`99-roce-linkup.yaml` とは関係がなく，適用は続く．`50-cloud-init.yaml` は cloud-init が作り直すことがあるので，直さない

netplan は `addresses`/`dhcp` を持たないインタフェースでも、systemd-networkd renderer 配下では既定の ActivationPolicy によりリンクを up にする。

確認:

```bash
for ib in /sys/class/infiniband/mlx5_*; do
  d=$(basename "$ib"); net=$(ls "$ib/device/net/" 2>/dev/null | head -1)
  echo "$d -> $net state=$(cat "$ib/ports/1/state") phys=$(cat "$ib/ports/1/phys_state")"
done
```

期待: 結線済み PF が `state=4: ACTIVE` / `phys=5: LinkUp`。ケーブル未接続なら `phys=2: Polling`（`ip link` 上は `NO-CARRIER`）となり、admin down は解消したことがわかる。再起動後も同じ状態が維持されれば恒久化成功。

#### 2-2. PCIe

GPU と NIC の間の PCIe の経路で，GPU と NIC が直接（P2P で）通信できるようにする．

##### 2-2-1. ACS (Access Control Services)

PCIe スイッチが ACS を有効にしていると、GPU と NIC 間の P2P（Peer-to-Peer）通信がルートコンプレックス経由に迂回され、レイテンシ・帯域が悪化する。

**GDAKI（GPU が NIC を直接動かす送受信）では性能劣化にとどまらない**。GPU→NIC 方向の doorbell（MMIO write）が上流へ迂回させられた結果、IOMMU に該当アドレスの登録が無ければ**黙って破棄される**。doorbell は posted write なのでエラーも出ず、「接続は成立するがデータが流れない」という沈黙の失敗になりうる。GDAKI を使う場合は ACS 無効を**必須条件**として扱うこと．

GPU と NIC の間の PCIe パス上で ACS が無効であることを確認する。

> 出典: [GPUNetIO Installation and Setup (3.4.0)](https://networking-docs.nvidia.com/doca/archive/3-4-0/gpunetio-installation-and-setup) — "PCIe Configuration"

```bash
sudo lspci -tvvv | grep -i mellanox -C 5
```

出力はツリー形式で、GPU と NIC がどのブリッジ配下にあるかが視覚的にわかる。
[0-1-3](#0-1-3-gpu-と-nic-のトポロジ) で特定した GPU と NIC の PCIe アドレスをツリー内で探し、両者の間にあるブリッジを特定する。

出力例:

```
+-08.0-[68-6b]----00.0-[69-6b]--+-00.0-[6a]--+-00.0  ConnectX-6 (PF port1)
                                 |            +-00.1  ConnectX-6 (PF port2)
                                 |            +-00.2  ConnectX-6 (VF)
                                 |            \-00.3  ConnectX-6 (VF)
                                 \-10.0-[6b]----00.0  NVIDIA L4
```

このツリーから P2P パス上のブリッジを読み取る:

```
NIC (6a:00.0) → 69:00.0（NIC 側下流ポート）
                    ↕ スイッチ内部
GPU (6b:00.0) → 69:10.0（GPU 側下流ポート）
                    ↑
              68:00.0（上流ポート＝共通親）
```

確認すべきブリッジは、このパス上の **3つ**．ブリッジのアドレスはノードごとに違うので，ノードごとにツリーから読み取る:

```bash
for dev in 68:00.0 69:00.0 69:10.0; do
  echo -n "$dev: "
  sudo lspci -s "$dev" -vvv 2>/dev/null | grep "ACSCtl:" || echo "ACS capability なし"
done
```

結果の読み方:
- **`ACSCtl` が出力されない** → そのブリッジは ACS 機能を持たない（問題なし）
- **`ACSCtl: SrcValid- TransBlk- ...` （全て `-`）** → ACS は無効（問題なし）
- **`ACSCtl: SrcValid+ TransBlk+ ...` （`+` あり）** → ACS が有効（P2P 通信が迂回される）

ACS が有効な場合、BIOS で無効化するのが推奨（手で行う: BIOS の設定）．コマンドで無効化する場合（再起動で元に戻る）:

```bash
sudo setpci -s <ACS有効なブリッジのアドレス> ECAP_ACS+0x6.w=0000
```

##### 2-2-2. IOMMU

パケット受信の問題を引き起こす場合がある。

**`/proc/cmdline` だけでは判定しないこと。**

- `/proc/cmdline` は、起動時に GRUB がカーネルに**何を指示したか**（依頼書）を表示するだけ。
- `/sys/class/iommu` は、カーネルが**実際に IOMMU を有効にして動いているか**（結果）を表す。

この2つは必ずしも一致しない。カーネルコマンドラインに `iommu=` の指定が無い場合、カーネルは「指定が無いなら自分で判断する」というデフォルト動作を取る。その判断材料の一つが BIOS/ファームウェア側の VT-d（Intel）/ AMD-Vi（AMD）設定であり、これが有効なプラットフォームでは、**cmdline に何も指定していなくても IOMMU が実際には有効になっている**ことがある。つまり「依頼書（cmdline）に何も書いていない」＝「無効」とは限らず、最終的な結果（`/sys/class/iommu`）を直接見る必要がある（判定スクリプト（[4-2](#4-2-確認スクリプト)）もこの2段構えになっている）。

```bash
cat /proc/cmdline | tr " " "\n" | grep -i iommu   # GRUBが渡した起動オプションを確認（依頼書）
ls -A /sys/class/iommu                             # 実際にIOMMUが有効か確認（結果）
```

期待: `cat /proc/cmdline` が `iommu=off` または `intel_iommu=off` を含む、**かつ** `ls -A /sys/class/iommu` が空（＝何も出力されない）。cmdline にパラメータが無くても `/sys/class/iommu` が非空（＝何か出力される）なら、IOMMU は有効（BIOS 側で有効化されている）とみなす。

有効な場合:

```bash
sudo vim /etc/default/grub
# GRUB_CMDLINE_LINUX_DEFAULT に追加: iommu=off intel_iommu=off
sudo update-grub
sudo reboot
```

元に戻す（IOMMU 再有効化）:

```bash
sudo vim /etc/default/grub
# GRUB_CMDLINE_LINUX_DEFAULT から iommu=off intel_iommu=off を削除
sudo update-grub
sudo reboot
```

> **トラブルシューティング: `/etc/default/grub` を編集して reboot したのに反映されない**
> `/etc/default/grub` は編集するだけでは効かない。ブートローダが実際に読むのは `update-grub`（`grub-mkconfig`）が生成する `/boot/grub/grub.cfg` であり、**この変換ステップを飛ばして reboot すると、何度再起動しても古いカーネルコマンドラインのまま起動し続ける**。
>
> 切り分け手順:
> ```bash
> grep GRUB_CMDLINE /etc/default/grub   # 編集した内容が残っているか
> grep -i iommu /boot/grub/grub.cfg     # update-grub が反映されているか
> ```
> `/etc/default/grub` には残っているのに `grub.cfg` に無い場合は `sudo update-grub` を実行してから **改めて reboot** する。UEFI環境では `/boot/grub/grub.cfg` 以外にもう一つ grub.cfg（例: `/boot/efi/EFI/<distro>/grub.cfg`）が存在し、そちらが実際に読まれているケースもあるため、`sudo find /boot -iname "grub.cfg"` で全て洗い出して確認すること。

#### 2-3. GPU のカーネルの層

GPU のメモリを NIC に登録できるように，GPU のドライバを整える．

> 出典: [GPUNetIO Installation and Setup (3.4.0)](https://networking-docs.nvidia.com/doca/archive/3-4-0/gpunetio-installation-and-setup) — "GPU Configuration"

DOCA は GPU メモリを NIC に登録する方式として `dmabuf`（デフォルト・推奨）と `nvidia-peermem`（レガシーフォールバック）の2つをサポートする。

NVIDIA のドライバ（KMD）はホストのカーネルに入り、Pod もこれを共有する．

##### 2-3-1. nvidia-peermem と、DKMS 版のドライバ

dmabuf が使えない環境（あるいは非対応であることが判明した環境）で使われるフォールバック方式。GPUNetIO（RDMA/dmabuf）を使う場合、**どの種類のドライバが入っているか**が致命的に重要になる。これは実際にハマった問題（`nvidia-peermem` が `Invalid argument` でロードできない）の根本原因なので、初めて触る人向けに背景から説明する。

> **Note**: [1 章](#1-前提環境クラスタgpudranumaflow)の numaflow-dra-ansible は，`ubuntu-drivers install --recommended` でドライバを入れる（`roles/nvidia_driver/tasks/main.yml`）．これが prebuilt と DKMS のどちらになるかは，まだ確かめていない．確かめた後，prebuilt なら ansible の側を DKMS 版で入れるように直す予定である．それまでは，この項で DKMS 版に入れ替える．

**背景: NVIDIA ドライバの2つの配布形態**

NVIDIA の GPU ドライバは Linux カーネルに組み込む「カーネルモジュール」（`.ko` ファイル）を含んでいる。Ubuntu では、このカーネルモジュールの作られ方が2種類ある。

| 種類 | パッケージ名の例 | 作られるタイミングと場所 | 例え |
|---|---|---|---|
| **prebuilt（事前ビルド）** | `nvidia-driver-580-open` | NVIDIA/Canonical のビルドサーバー上で、あらかじめコンパイル済みの `.ko` を配布 | 工場で完成品を作って出荷する |
| **DKMS（Dynamic Kernel Module Support, ローカルビルド）** | `nvidia-dkms-580-open` | インストール時（またはカーネル更新時）に、**自分のマシン上で**ソースコードからコンパイルする | 現地で部品を組み立てる |

普段（GPUを表示や機械学習だけに使う場合）はどちらでも動作に大きな違いはない。問題は **RDMA（`nvidia-peermem`）を使う場合**に表面化する。

**なぜ prebuilt だと RDMA が動かないのか**

`nvidia-peermem` というカーネルモジュールは、GPU メモリを NIC（ConnectX 等）に直接見せるための「橋渡し役」で、Mellanox の RDMA サブシステム（`ib_core`, `mlx5_ib` — これらは MLNX_OFED(Open Fabrics Enterprise Distribution) / DOCA-OFED が提供する）が用意する専用の関数（`ib_register_peer_memory_client`）を呼び出すことで動作する。

ここで重要なのは、`nvidia-peermem` のソースコードは **「ビルドする瞬間に、その関数が実際に存在するかどうか」を確認してから、対応コードを含めるかどうかを決める**という点である。

- **DKMS の場合**: MLNX_OFED / DOCA-OFED を先にインストールしておけば、DKMS がローカルでビルドする際にその関数を発見でき、RDMA 対応コードを含めてコンパイルしてくれる
- **prebuilt の場合**: NVIDIA/Canonical のビルドサーバーには当然 MLNX_OFED は入っていないので、その関数は「存在しない」ものとして扱われ、RDMA 対応コードが**そもそも含まれずに**ビルドされる。結果として `nvidia-peermem.ko` は「常に失敗する空の実装」になる

つまり、MLNX_OFED を後からインストールしても、**prebuilt 版の `.ko` ファイル自体は再ビルドされないので何も変わらない**。これが「MLNX_OFED も DOCA-Host も正しく入れたはずなのに `nvidia-peermem` が `modprobe: ERROR: could not insert 'nvidia_peermem': Invalid argument` で失敗する」という事象の正体である。しかも RDMA 対応コード自体が存在しないため、失敗時にカーネルログ（`dmesg`）にも手がかりが一切残らない。

> 出典: [CUDA GPUDirect RDMA (Section 4.7, "Using nvidia-peermem")](https://docs.nvidia.com/cuda/gpudirect-rdma/) — "If the NVIDIA GPU driver is installed before MLNX_OFED, the GPU driver must be uninstalled and installed again to make sure `nvidia-peermem` is compiled with the RDMA APIs that are provided by MLNX_OFED." 公式にも、GPUドライバはMLNX_OFEDより後に導入（または入れ直し）することが明記されている。

**確認方法**

まず、現在入っているドライバが prebuilt か DKMS かを確認する:

```bash
# インストールされているパッケージ名を確認（"-dkms-" が含まれるかどうかで判別）
dpkg -l | grep -E '^ii\s+nvidia-(driver|dkms)-[0-9]+(-open)?\s' | awk '{print $1, $2}'

# DKMS 管理下にあるかどうか（DKMS なら nvidia のエントリが表示される）
dkms status | grep -i nvidia || echo "DKMS 管理下の nvidia モジュールなし"
```

より確実な方法として、実際にビルドされた `nvidia-peermem.ko` に RDMA 対応コードが含まれているかを直接確認する（バージョン番号や種類の判定に頼らず、機能そのものを見る）。`nvidia-peermem.ko` は `.ko.zst`（zstd圧縮）で配置されることがあり、`nm` は圧縮ファイルを直接読めないため解凍してから確認する:

```bash
mod=$(find /lib/modules/$(uname -r) -name "nvidia-peermem.ko*" | head -1)
case "$mod" in
  *.zst) zstd -d -f -o /tmp/nvidia-peermem.ko "$mod"; mod=/tmp/nvidia-peermem.ko ;;
esac
nm -u "$mod" 2>/dev/null | grep peer_memory_client
```

`ib_register_peer_memory_client` / `ib_unregister_peer_memory_client` が出力されれば RDMA 対応でビルドされている。**何も出力されなければ、その `nvidia-peermem.ko` は RDMA 非対応であり、`modprobe` は必ず `Invalid argument` で失敗する。**

**prebuilt から DKMS への切り替え手順**

> 出典:
> - [NVIDIA Driver Installation Guide — Ubuntu](https://docs.nvidia.com/datacenter/tesla/driver-installation-guide/ubuntu.html) — compute 専用（GPU描画を使わない）ノード向けに `apt -V install libnvidia-compute nvidia-dkms-open` を明記。ヘッドレスな GPU ノードでは DKMS 版のインストールが公式に推奨されている。
> - [NVIDIA Driver Installation Guide — Removing the Driver](https://docs.nvidia.com/datacenter/tesla/driver-installation-guide/removing-the-driver.html) — Ubuntu 向けの完全アンインストールコマンド（下記手順1で使用）。

> **Note（パッケージ命名規則）**: ドライバブランチ 590 以降、Ubuntu パッケージ名からブランチ番号が削除された（例: `nvidia-dkms-590-open` ではなく `nvidia-dkms-open`）。589 以前のブランチが残った状態で無印パッケージ（`nvidia-dkms-open` 等）をインストールしようとすると、`nvidia-kernel-common` と `nvidia-kernel-common-<旧ブランチ番号>` が衝突し `apt install` が失敗する（実際に遭遇した事象）。これを避けるため、手順1で**ワイルドカードによる完全な旧パッケージ削除**を行ってから手順3に進むこと。

> **Note**: ドライバを外すと，そのノードで GPU を使っている Pod は動かなくなる．GPU を使う Pod を止めてから行う．

RDMA 非対応と判明した場合、以下の手順で DKMS 版に切り替える。順序が重要（MLNX_OFED / DOCA-Host が先に入っている状態で、ドライバをビルドし直す。根拠は前掲の [CUDA GPUDirect RDMA (Section 4.7)](https://docs.nvidia.com/cuda/gpudirect-rdma/) 出典を参照）:

```bash
# 1. 現在のドライバ関連パッケージを（バージョン番号に関わらず）完全に削除
#    出典: NVIDIA Driver Installation Guide "Removing the Driver" (Ubuntu 22.04/24.04/26.04)
sudo apt remove --autoremove --purge -V \
  cuda-compat\* cuda-drivers\* libnvidia-cfg1\* libnvidia-compute\* \
  libnvidia-decode\* libnvidia-encode\* libnvidia-extra\* libnvidia-fbc1\* \
  libnvidia-gl\* libnvidia-gpucomp\* libnvidia-nscq\* libnvsdm\* \
  libxnvctrl\* nvidia-dkms\* nvidia-driver\* nvidia-fabricmanager\* \
  nvidia-firmware\* nvidia-headless\* nvidia-imex\* nvidia-kernel\* \
  nvidia-modprobe\* nvidia-open\* nvidia-persistenced\* nvidia-settings\* \
  nvidia-xconfig\* xserver-xorg-video-nvidia\*

# 2. MLNX_OFED / DOCA-Host が導入済みであることを再確認（2-1-2）
dpkg -l | grep doca-all

# 3. DKMS 版をインストール（このタイミングでローカルビルドが走り、
#    MLNX_OFED の RDMA シンボルを検出してくれる）
sudo apt install -y libnvidia-compute nvidia-dkms-open

# 4. ビルド結果を確認（"installed" になっていること）
dkms status | grep -i nvidia

# 5. 再起動（必須）
#    出典: NVIDIA Driver Installation Guide "Ubuntu" — "Reboot the System" (# reboot)
#    dkms install はディスク上に新しい .ko を配置するだけで、既にロード中の旧モジュール
#    （nvidia / ib_core / mlx5_ib 等）は自動的に入れ替わらない。再起動しないまま確認すると
#    "NVRM: API mismatch" や "Unknown symbol" のようなバージョン不整合エラーになる。
sudo reboot
```

再起動後、以下で確認する:

```bash
# NVIDIA ドライバが新しいバージョンでロードされていること
head -1 /proc/driver/nvidia/version

# nvidia-peermem.ko が RDMA 対応でビルドされているか（.ko.zst の場合は解凍してから確認）
mod=$(find /lib/modules/$(uname -r) -name "nvidia-peermem.ko*" | head -1)
case "$mod" in
  *.zst) zstd -d -f -o /tmp/nvidia-peermem.ko "$mod"; mod=/tmp/nvidia-peermem.ko ;;
esac
nm -u "$mod" | grep peer_memory_client && echo "OK: RDMA対応ビルド" || echo "FAIL"

# ib_core が実際にシンボルをエクスポートしているか（再起動前は空になることが多い）
grep -w ib_register_peer_memory_client /proc/kallsyms && echo "OK" || echo "FAIL: ib_core 未ロードまたはシンボル未エクスポート"

# 最後に modprobe が成功するか
sudo modprobe nvidia-peermem

# カーネルモジュールが読み込まれたことを確認
lsmod | grep nvidia_peermem
```

> **Note**: この問題は DOCA-Host（2-1-2）のインストール手順に不備があったわけではない．ドライバの種類（prebuilt/DKMS）は本手順書の手順とは独立に、node のプロビジョニング時点で決まっていることが多い。まずこの項で prebuilt/DKMS を判別することを推奨する．

##### 2-3-2. dmabuf の前提

dmabuf 方式が使われるためには、以下の条件が成立している必要がある。いずれもこの項で新たに何かをインストールするわけではなく、**既に別の項で導入済みのはずの内容を確認するだけ**である（各条件がどの項の作業で満たされるかを併記する）。

**① Linux Kernel が 6.2 以降であること**（本手順書のスコープ外。OS 自体の選択）

```bash
uname -r
```

期待: バージョンが `6.2` 以降。

**② `libibverbs` が dmabuf ベースのメモリ登録 API（`ibv_reg_dmabuf_mr`）に対応していること**（2-1-2「DOCA-Host」で `doca-all` を導入した際に含まれる、DOCA-OFED 独自ビルドの `libibverbs` が対応済みのはず）

> **バージョン番号では確認しないこと**: 公式ドキュメントは「`libibverbs` 1.14.44 以降」を要件として挙げているが、DOCA-Host 導入後の `libibverbs` は `dpkg -l` で表示されるパッケージバージョン（例: `2604.0.7-1`）が上流 `rdma-core` の番号体系（`50.0` 等）と異なる独自の表記であり、公式が要件として挙げる `1.14.44` という数字と単純比較できない。バージョンではなく、dmabuf 登録に実際に使う API シンボルが存在するかを直接確認する方が確実。

```bash
nm -D $(ldconfig -p | grep libibverbs.so.1 | awk '{print $NF}') | grep dmabuf
```

期待: `ibv_reg_dmabuf_mr` を含む行（例: `... T ibv_reg_dmabuf_mr@@IBVERBS_1.12`）が出力されること。出力がなければ dmabuf 非対応の `libibverbs` であり、DOCA-Host の再インストールが必要。

**③ NVIDIA ドライバが `nvidia-open`（Open Kernel Module）であること**（2-3-1 で `nvidia-dkms-open` を入れていれば満たされる）

```bash
head -1 /proc/driver/nvidia/version
```

期待: 出力に `Open Kernel Module` を含むこと（例: `NVRM version: NVIDIA UNIX Open Kernel Module for x86_64  580.xx.xx  ...`）。含まれない場合は Open Kernel Module ではないドライバが入っており、`-open` 版への入れ替えが必要．

> **Note**: アプリケーションをビルドする CUDA Toolkit も dmabuf のエクスポートに対応している必要があるが，これはホストのカーネルの層ではないので，この手順書では扱わない（Pod では，イメージの中の CUDA が使われる）．

##### 2-3-3. Persistence と、ドライバを入れた後の作業

**Persistence Mode**: アプリケーション起動時のレイテンシ削減のため、GPU の Persistence Mode を有効化しておく:

```bash
sudo nvidia-smi -pm 1
```

> **Note**: `nvidia-smi -pm 1` はドライバの**実行時状態**を変更するだけで、**再起動で解除される**（揮発性）。恒久的には下の **Persistence Daemon**（`nvidia-persistenced`）を使う。公式は Persistence Mode よりも Persistence Daemon を推奨しており、Daemon が `active (running)` であれば `nvidia-smi -pm 1` の手動実行は不要になる。ここでは動作確認の暫定手段として有効化している。

**Post-installation Actions**

> 出典: [NVIDIA Driver Installation Guide — Post-installation Actions](https://docs.nvidia.com/datacenter/tesla/driver-installation-guide/post-installation-actions.html)。ドライバのインストール/切り替え後に手動で行うべき項目として、公式に3つが挙げられている。

1. **Persistence Daemon の確認**: ドライバ状態を永続化するユーザースペースデーモン。公式ドキュメントは「Persistence Mode（`nvidia-smi -pm 1`）よりも Persistence Daemon の方が優れている」と明記している。パッケージに同梱の systemd preset により自動的に有効化されるため、まず稼働確認のみ行う:

   ```bash
   systemctl status nvidia-persistenced
   ```

   `enabled`/`active (running)` であれば追加対応は不要。

2. **ドライババージョンの確認**:

   ```bash
   cat /proc/driver/nvidia/version
   ```

3. **Local Repository の削除**: ドライバをローカルリポジトリ形式（`.deb` をダウンロードして `dpkg -i` する方式）でインストールした場合のみ必要な後片付け（`apt remove --purge nvidia-driver-local-repo*`）．2-3-1 のように apt のリポジトリから入れた場合は，該当しない．

##### 2-3-4. GPU BAR1 Size

GPU メモリのバッファマッピングに BAR1 空間を使用する。一部の GPU（RTX 系など）は BAR1 が 256 MiB 程度と小さく、不足すると DOCA mmap が GPU メモリバッファを NIC にマップできずアプリケーションがエラー終了する。

```bash
nvidia-smi -q | grep -i bar -A 3
```

期待: Total が十分な値（L4: 32GB、A100: 128GB が一般的）。
不足する場合は BIOS で "Resizable BAR" を有効にする（手で行う: BIOS の設定）．

##### 2-3-5. root 以外で使う設定（Running without Root Privileges）

Ethernet を使う DOCA GPUNetIO のサンプル/アプリケーションは DOCA Flow に依存するため、`sudo` または root 権限での実行が必須。

一方、Verbs / RDMA / DMA サンプルはドライバオプションを有効化すれば非 root で実行できる:

```bash
cat <<EOF | sudo tee /etc/modprobe.d/nvidia.conf
options nvidia NVreg_RegistryDwords="PeerMappingOverride=1;"
EOF
```

設定後、コールドリブートが必要。

確認:

```bash
grep RegistryDwords /proc/driver/nvidia/params
```

#### 2-4. SR-IOV の VF

DRANET のインストール**前に**、各ワーカーノードの RDMA 対応 NIC 上に SR-IOV Virtual Function（VF）が存在している必要があります。DRANET の DaemonSet は起動時にノードのインターフェースをスキャンするため、VF がまだ存在しなければ `ResourceSlice` エントリとして表示されません。

> VF の作成はノードごとに一度だけ行えば十分です（systemd で永続化すれば再起動後も維持されます — [2-4-2](#2-4-2-vf-作成の再起動後の永続化) 参照）。以前のセットアップで既に VF が存在する場合は、作り直さずに、[2-4-1](#2-4-1-vfの作成) の手順 4 で確かめてください。確かめが通らない場合は、手順 2・3 で作り直してください。MAC を設定する前にドライバに結びつけた VF は、見えていても、node GUID が RDMA CM で使えない値になっています。

##### 2-4-1. VFの作成

各ワーカーノードで行う。手順 1・3・4 は、その場で実行するコマンド。手順 2 はスクリプトのファイルを書き込むだけで、中身は手順 3 で初めて動く。

**手順 1. PF を特定し、作れる VF の数を確かめる**

```bash
# Ethernetの場合（head -1 or -2 でポートを選択）
# VF があると、VF も PF と同じ PCI アドレスでマッチするため、vN の名前を除く
PCI_ADDR=$(lspci | grep -i mellanox | head -1 | awk '{print $1}')
IFACE=$(ls -l /sys/class/net/ | grep "$PCI_ADDR" | grep -v 'v[0-9]' | awk '{print $9}')

# InfiniBandの場合（head -1 or -2 でACTIVEなデバイスを選択）
RDMA_DEV=$(ls /sys/class/infiniband/ | head -1)
IFACE=$(ls /sys/class/infiniband/${RDMA_DEV}/device/net/ | head -1)

echo ${IFACE}
# 期待値: PF のインタフェース名が 1 つ（例: enp106s0f0np0）
cat /sys/class/net/${IFACE}/device/sriov_totalvfs
# 期待値: 作成可能な VF の数
```

**手順 2. VF を作成するスクリプトを置く**

下のスクリプトを `/usr/local/sbin/sriov-vf-create.sh` に書き込む。PF と VF の数を渡すと、次を行う。

1. PF の MTU を 9000 にする（RDMA が、パケットの最大の大きさである 4096 バイトを使えるようにするため）
2. 既存の VF を消す（作り直すときのため）
3. ドライバへの自動の結びつけを止めて、VF を作る
4. VF ごとに一意の MAC を設定する（`02:<PF の MAC の下位 3 バイト>:00:<VF 番号>`）
5. 自動の結びつけを戻し、各 VF を `mlx5_core` に結びつける
6. 各 VF の MTU を 9000 にする（VF は PF の MTU を引き継がず、1500 で作られる）

MAC は、VF をドライバに結びつける前に設定する必要がある。MTU は、9000 バイトのフレームを通すスイッチが要る（下の注）。2-4-2 の systemd サービスも、同じスクリプトを呼ぶので、MTU も起動のたびに設定し直される。

```bash
cat <<'EOF' | sudo tee /usr/local/sbin/sriov-vf-create.sh
#!/bin/bash
# 使い方: sriov-vf-create.sh <PF のインタフェース名> <VF の数>
set -euo pipefail
PF=$1
NUMVFS=$2
MTU=9000
D=/sys/class/net/${PF}/device

# PF の MTU: RoCE のヘッダの分の余裕を残し、active_mtu を 4096 にする
ip link set ${PF} mtu ${MTU}

# 既存の VF を消す（作り直すときのため）
echo 0 > ${D}/sriov_numvfs
# VF を作っても、ドライバに自動で結びつけない
echo 0 > ${D}/sriov_drivers_autoprobe
echo ${NUMVFS} > ${D}/sriov_numvfs

# VF の MAC = 02:<PF の MAC の下位 3 バイト>:00:<VF 番号>（ノード・ポート・VF ごとに一意）
IFS=: read -ra M < /sys/class/net/${PF}/address
for ((n = 0; n < NUMVFS; n++)); do
  ip link set ${PF} vf ${n} mac $(printf '02:%s:%s:%s:00:%02x' ${M[3]} ${M[4]} ${M[5]} ${n})
done

# 0 のままだと手での bind も断られるので、bind の前に 1 に戻す
echo 1 > ${D}/sriov_drivers_autoprobe
for ((n = 0; n < NUMVFS; n++)); do
  basename $(readlink ${D}/virtfn${n}) > /sys/bus/pci/drivers/mlx5_core/bind
done

# VF の MTU: VF のインタフェースは bind の後にできる。udev が名前を付け終えるのを待ってから設定する
udevadm settle
for ((n = 0; n < NUMVFS; n++)); do
  ip link set $(ls ${D}/virtfn${n}/net/) mtu ${MTU}
done
EOF
```
```
sudo chmod +x /usr/local/sbin/sriov-vf-create.sh
```

**手順 3. スクリプトで VF を作る**

既存の VF は消して作り直すので、VF を使っている Pod があれば先に消しておく。VF は 2 つあれば E2E テストに十分（vertex Pod ごとに 1 つ）。

```bash
sudo /usr/local/sbin/sriov-vf-create.sh ${IFACE} 2
```

**手順 4. VF を確かめる**

```bash
# VF のネットワークインターフェースが存在することを確認
ip link show | grep -E 'vf '

# VF の PCI デバイスが見えることを確認
lspci | grep -i 'virtual function'
# 期待値: VF ごとに 1 行（例: "04:00.2 ... Virtual Function"）

# VF の RDMA デバイスの node GUID が 0 でないことを確認
cat /sys/class/net/${IFACE}/device/virtfn*/infiniband/*/node_guid
# 期待値: VF ごとに 1 行。0000:0000:0000:0000 ではなく、VF ごとに違う値
#   （例: MAC 02:8a:04:e6:00:00 の VF なら 028a:04ff:fee6:0000）

# PF の MTU と、PF の RDMA デバイスの RDMA のパケットの大きさ（active_mtu）を確認
cat /sys/class/net/${IFACE}/mtu
# 期待値: 9000
ibv_devinfo -d $(ls /sys/class/net/${IFACE}/device/infiniband/) | grep active_mtu
# 期待値: active_mtu: 4096 (5)

# 各 VF の MTU と、各 VF の RDMA デバイスの active_mtu を確認
cat /sys/class/net/${IFACE}/device/virtfn*/net/*/mtu
# 期待値: VF ごとに 1 行、9000
for d in /sys/class/net/${IFACE}/device/virtfn*/infiniband/*; do ibv_devinfo -d $(basename $d) | grep active_mtu; done
# 期待値: VF ごとに 1 行、active_mtu: 4096 (5)
```

`make verify-baremetal-env`（[4-2. 確認スクリプト](#4-2-確認スクリプト)）は、同じことを全ワーカーノードで確かめ、ノードの間で node GUID が重ならないことも、`[2-4-1]` の行で判定する。各ノードで `hack/verify-node.sh` を ssh で流すので、実行する場所から各ワーカーノードに、パスワードなしで ssh できる必要がある。

> **注：MAC を設定してから VF をドライバに結びつける理由**
> - VF の node GUID（RDMA デバイスの識別子）は、PF の側で VF の MAC を設定したときに、NIC が MAC から作ります（MAC の前半 3 バイトと後半 3 バイトの間に `ff:fe` が入る）。MAC を一度も設定していない VF の GUID は `0` です。
> - VF の RDMA デバイスは、VF がドライバ（mlx5_core）に結びついたときに GUID を 1 回だけ読み、その後は読み直しません。
> - `sriov_numvfs` に書くだけだと、VF は作った直後にドライバに結びつきます。そのため GUID は `0` のままになり、Pod の中の RDMA CM（librdmacm）が VF を「デバイスなし」と扱って、CM モードの接続が失敗します。
> - `sriov_drivers_autoprobe` を 0 にすると、自動の結びつけだけでなく、**手での bind も `No such device` で断られます**。そのため、スクリプトでは bind の前に 1 に戻しています。1 に戻しても、すでにある VF が勝手に結びつくことはありません。
> - InfiniBand モードの VF では、MAC から GUID は作られません（`ip link set <PF> vf <N> node_guid ...` で設定します）。この手順で確認したのは Ethernet（RoCE）モードだけです。

> **注: PF の MTU を 9000 にする理由**
> - 通信の速度を高めるため，ジャンボフレームでよく使う 9000 にしています。
> - ノードの間のスイッチのポートは、すべて 9000 バイトのフレームを通す必要があります。通さないと、大きいパケットが落ちます。
> - VF は PF の MTU を引き継ぎません。PF が 9000 でも、VF は 1500 で作られます。そのため、スクリプトは各 VF の MTU も設定します。VF のインタフェースはドライバに結びつけるまでできないので、結びつけた後に設定します。
> - MAC と同じく、`ip link set` で設定した MTU も、どこにも保存されないため，2-4-2 のサービスによって永続化します．
> - MTUの値はpodの内部にも引き継がれます．

> **注：VF のリンクは上げなくてよい**
> - 作ったばかりの VF は、ホストでは `DOWN` のままです。上げなくても、DRANET は VF を ResourceSlice に載せ、Pod に渡すときに Pod の中でリンクを上げます（DRANET `v1.3.0-29-g1b7c7e5` の `pkg/driver/hostdevice.go` の `nsAttachNetdev`）。Pod が消えて VF がホストに戻るときも、DRANET がホストでリンクを上げます。
> - そのため、ホストで VF が `DOWN` でも、`UP` でも、どちらも正常です。2026-11-29 に、両ノードの VF を `DOWN` にした状態から、2 つの Pod の間で RDMA CM の接続が通ることを確かめました。

gpu-direct ワークロードを実行するすべてのワーカーノードで同じ操作を繰り返してください。

##### 2-4-2. VF 作成の再起動後の永続化

 2-4-1 で行った VF の作成（`sriov_numvfs` への書き込み）と MAC の設定（`ip link set <PF> vf <N> mac ...`）は、動いているカーネルの状態（sysfs）を変えるだけで、どこにも保存されない。再起動すると、NIC のドライバは VF が 0個の状態から始まる。

そこで、systemd のサービスで、起動のたびに 2-4-1 のスクリプトを動かす。サービスから `sriov_numvfs` に直接書くのではなく、スクリプトを呼ぶのは、node GUID を `0` にしないためである。`sriov_numvfs` に書くだけだと、VF は MAC がないまま作られた直後にドライバに結びつき、GUID は `0` のまま固まる（2-4-1 の注）。

**oneshot サービスとは**：`Type=oneshot` の systemd サービスは、コマンドを 1 回動かし、コマンドが終わったら完了とする。デーモン（sshd、kubelet など）のようにプロセスが動き続けることはない。VF の作成は起動のたびに 1 回行えば済む作業なので、oneshot にする。

各ワーカーノードで行う。手順 1 はファイルを書き込むだけで、手順 2〜4 はその場で実行するコマンド。

**手順 1. ユニットのファイルを書く**

```bash
cat <<EOF | sudo tee /etc/systemd/system/sriov-vf@.service
[Unit]
Description=Create SR-IOV VFs on %i
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/sriov-vf-create.sh %i 2
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
```

| 行 | 意味 |
|---|---|
| `sriov-vf@.service`（ファイル名） | `@` はテンプレートの印。`sriov-vf@<PF>.service` として有効にすると、`<PF>` が `%i` に入る |
| `After=` / `Wants=network-online.target` | ネットワークの準備ができた後に動かす |
| `Type=oneshot` | コマンドを 1 回動かし、終わったら完了とする |
| `ExecStart=/usr/local/sbin/sriov-vf-create.sh %i 2` | 動かすコマンド。2-4-1 のスクリプトに、PF（`%i`）と VF の数（2）を渡す |
| `RemainAfterExit=yes` | コマンドが終わった後も、サービスを `active (exited)` として残す。同じ起動の中で 2 回動かず、結果を `systemctl status` で見られる |
| `WantedBy=multi-user.target` | `enable` すると、起動のたびに動く |

**手順 2. PF 名を特定する**

```bash
# VF 作成後は VF も同じ PCI アドレスでマッチするため、vN サフィックスを除外する
# head -1 or -2
PCI_ADDR=$(lspci | grep -i mellanox | head -1 | awk '{print $1}')
PF_NAME=$(ls -l /sys/class/net/ | grep "$PCI_ADDR" | grep -v 'v[0-9]' | awk '{print $9}')
```

**手順 3. サービスを読み込み、有効にする**

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now sriov-vf@${PF_NAME}.service
```

- `daemon-reload` は、systemd にユニットのファイルを読み直させる。systemd は読み込んだユニットを覚えているので、これをしないと、書き直したファイル（`sriov_numvfs` に直接書く古い版を差し替えた場合など）が効かない。
- `enable` は起動のたびに動くように登録し、`--now` は今すぐにも動かす。初めて入れるときはスクリプトが動き、VF を消して作り直すので、VF を使っている Pod があれば先に消しておく。サービスがすでに `active (exited)` なら、`--now` は動かし直さない。2-4-1 で作った VF はそのまま残り、新しい `ExecStart` は次の起動から効く。

**手順 4. サービスを確かめる**

```bash
systemctl cat sriov-vf@${PF_NAME}.service | grep ExecStart
# 期待値: ExecStart=/usr/local/sbin/sriov-vf-create.sh %i 2
#   （"echo 2 > .../sriov_numvfs" なら古い版。次の起動で node GUID が 0 に戻る）
systemctl is-enabled sriov-vf@${PF_NAME}.service
# 期待値: enabled
systemctl status sriov-vf@${PF_NAME}.service --no-pager | grep Active
# 期待値: active (exited)
```

`make verify-baremetal-env` は、`ExecStart` と `is-enabled` を全ワーカーノードで確かめ、`[2-4-2]` の行で判定する。

#### 2-5. 再起動の後にやり直す設定（揮発性設定の一覧）

本章の手順のうち、以下は**実行中カーネル / PCIコンフィグ空間 / ドライバ実行時状態**に直接書き込むため、**再起動で失われる**。それぞれ恒久化の要否と手段を示す。

| 設定 | 揮発性コマンド | 恒久化の手段 | 恒久化の要否 |
|---|---|---|---|
| RoCE ポートのリンクアップ（2-1-4） | `sudo ip link set <iface> up` | netplan `99-roce-linkup.yaml`（2-1-4） | **必須**（恒久化手順あり） |
| ACS 無効化（2-2-1） | `sudo setpci -s <bridge> ECAP_ACS+0x6.w=0000` | BIOS で ACS を無効化 | ACS が有効な環境でのみ必要 |
| GPU Persistence Mode（2-3-3） | `sudo nvidia-smi -pm 1` | Persistence Daemon（`nvidia-persistenced`）を有効化 | Daemon が `active` なら不要 |
| VF の作成と，VF の MAC・MTU（2-4-1） | `sriov-vf-create.sh` | systemd のサービス（2-4-2） | **必須**（恒久化手順あり） |

> **対比（再起動で失われないもの）**: `mlxconfig set`（LINK_TYPE / KEEP_*_LINK_UP / SRIOV_EN / NUM_OF_VFS）は NIC ファームウェア(NVRAM)に書き込むため cold reboot でも残る。`/etc/modprobe.d/nvidia.conf`・GRUB の `iommu=off` はディスク上の設定ファイルで永続。APT パッケージ（`doca-all` / `nvidia-dkms-open` 等）も永続。

> **Note**: 2-3-1 の `modprobe nvidia-peermem` で読み込んだモジュールが，再起動の後にも読み込まれているかは，まだ確かめていない．判定スクリプト（[4-2](#4-2-確認スクリプト)）が，読み込まれているかを見る．

### 3. クラスタのセットアップ

DRANET、`dranet` DeviceClass、whereabouts、cert-manager、および gpu-direct-comm 自身のコンポーネント（CRD、controller manager、`webhook-whereabouts-numanetwork`）は `numaflow-dra-ansible` に**含まれません**。以下の置き換えを除き、[ローカルクラスタ](#ローカルクラスタ)と同じ手順でインストールします。

> この章の手順は、[4-1. 構築スクリプト（試作）](#4-1-構築スクリプト試作) でまとめて実行することもできます。

> この章では，まだどの Pod にも VF を付けない．ここで入れる部品は，Pipeline をデプロイしたときに働く．gpu-direct-comm の webhook が，Pipeline の Vertex に，`NumaNetwork` の `ResourceClaimTemplate`（コントローラが作る）を書き足す．Kubernetes がそこから Vertex の Pod ごとに `ResourceClaim` を作り，DRANET が VF を Pod に付ける．IP は，DRANET が `webhook-whereabouts-numanetwork` に問い合わせ，webhook が whereabouts で割り当てる．

インストール順序はコンポーネント間の依存関係に基づいています。各コンポーネントは前段のコンポーネントに依存します。

| ステップ | コンポーネント | 役割 | 依存先 |
|---------|-------------|------|--------|
| 3-1-1 | DRANET | ノードのインターフェースをスキャンし、DRA 経由で `ResourceSlice` オブジェクトとして公開する | ノード上に [2-4](#2-4-sr-iov-の-vf) の VF が存在すること |
| 3-1-2 | DeviceClass | どの `ResourceSlice` デバイスが割当対象かを Kubernetes に伝える CEL セレクタ | DRANET が VF を公開済みであること |
| 3-2-1 | whereabouts | `ipRange` から IP を割り当てる CNI IPAM プラグイン。webhook が読むノードごとの設定ファイルも生成する | — |
| 3-3-1 | cert-manager | controller manager の admission webhook 用の TLS 証明書を発行する | — |
| 3-3-2〜3-3-7 | gpu-direct-comm | controller + mutating webhook + BYODP webhook が VF 割当と IP 割当を結びつける | 上記すべて |

> 3-2-1 と 3-3-1 は 3-1 に依存しないので，3-1 との順序は問わない．ただし，3-3-2 の前に済ませておく必要がある．

#### 3-1. Pod に VF を割り当てるための準備

DRANET が各ノードの VF を `ResourceSlice` として公開し，DeviceClass が，そのうちどれを Pod が要求できるかを Kubernetes に伝える．

##### 3-1-1. DRANET のインストール

DRANET は各ノードのネットワークインターフェース（上で作成した VF を含む）をスキャンし、Kubernetes DRA 経由で `ResourceSlice` オブジェクトとして公開します。DRANET がなければ、クラスタは VF を Pod に割り当てる手段がありません。

[ローカルクラスタ > 3-1-1. DRANET のインストール](#3-1-1-dranet-のインストール) と同一です。`DynamicResourceAllocation` feature gate は前段の ansible playbook（`feature_gates_dra_master` ロール）が有効化するため、DRANET インストール後に `kubectl get resourceslice` が空の場合は `k3d-config.yaml` の編集ではなく、そのロールの実行結果を確認してください（`k3d-config.yaml` はローカルクラスタにのみ適用されます）。インストール後、SR-IOV VF が DRANET に認識されていることを確認してください。

```bash
kubectl get resourceslice -o yaml | grep -A5 'ifName' | grep -C4 '192'
# 期待値: VF のインターフェース名に対応するエントリが dra.net/type: sriov（または類似の値）とともに表示される
```

##### 3-1-2. DeviceClass の作成

`DeviceClass` は、DRANET が公開した `ResourceSlice` デバイスのうちどれが割当対象かをフィルタする CEL セレクタを定義します。DRANET の**後に**作成する必要があります。セレクタが参照する属性（例: `dra.net/sriov`）は、DRANET がデバイスを公開して初めて存在するためです。

ベアメタルの DeviceClass は SR-IOV VF のみにフィルタします。DRANET は VF に対してのみ `dra.net/isSriovVf: true` を設定します。PF、非 SR-IOV 物理 NIC、ソフトウェアインターフェースにはこの属性自体が存在しません:

```bash
kubectl apply -f config/testdata/e2e_deviceclass_dranet_baremetal.yaml
```

DeviceClass が作成されたことを確認します:

```bash
kubectl get deviceclass dranet-e2e-baremetal
# 期待値: AGE 付きで DeviceClass が表示される
```

想定するResourceSlice（GPUおよびNIC(VF)）が，ノードごとに公開されていることを確認する

> ResourceSliceはdriverが管理する複数のデバイスをまとめてResourceSliceとして公開する

```bash
kubectl get resourceslice -o custom-columns=NAME:.metadata.name,DRIVER:.spec.driver,NODE:.spec.nodeName
# 各ノード・ドライバごとのResourceSliceのNAMEを確認する

kubectl get resourceslice <リソース名> -o yaml
# spec.devices[].attributes.dra.net/ifName.string を確認し，VFのインタフェース名があることを確認する
```


#### 3-2. VF に IP を付けるための準備

whereabouts は，`NumaNetwork` の `ipRange` から IP を割り当てる IPAM である．これを DRANET とつなぐ部品は，gpu-direct-comm の CRD が要るので，3-3 で入れる（[3-3-5. webhook-whereabouts-numanetwork](#3-3-5-webhook-whereabouts-numanetwork-のビルドとデプロイ) と [3-3-6. DRANET の BYODP webhook 連携設定](#3-3-6-dranet-の-byodp-webhook-連携設定)）．

##### 3-2-1. whereabouts のインストール

[ローカルクラスタ > 3-2-1. whereabouts のインストール](#3-2-1-whereabouts-のインストール) と同一です。

#### 3-3. gpu-direct-comm のインストール

controller は `NumaNetwork` を `ResourceClaimTemplate`（DeviceClass を使用）に reconcile し、mutating webhook が Pipeline Pod にクレームを注入し、`webhook-whereabouts-numanetwork` が whereabouts を呼び出して IP を割り当てます。そのため、3-1・3-2・3-3-1 のコンポーネントがすべて準備済みである必要があります。

ベアメタルノードは `k3d image import` が使えないため、イメージは各ノードが pull できるレジストリへ push する必要があります。以下の項が [ローカルクラスタ > 3-3. gpu-direct-comm のインストール](#3-3-gpu-direct-comm-のインストール) の置き換えです。

##### 3-3-1. cert-manager のインストール

[ローカルクラスタ > 3-3-1. cert-manager のインストール](#3-3-1-cert-manager-のインストール) と同一です。

##### 3-3-2. gpu-direct-comm CRD のインストール

[ローカルクラスタ > 3-3-2. gpu-direct-comm CRD のインストール](#3-3-2-gpu-direct-comm-crd-のインストール) と同一です。

```bash
make install
kubectl get crd numanetworks.numaflow.numaproj.io
# 期待値: CREATED AT タイムスタンプ付きで CRD が表示される
```

##### 3-3-3. イメージ用レジストリの準備

ビルドを行うホストと、クラスタの全ノードの両方から到達可能なコンテナレジストリを用意（または既存のものを利用）してください（例: 社内Harbor等）。

レジストリアドレスを毎回 `make` コマンドに指定する手間を省くため、ローカル設定ファイルを作成できます:

```bash
cp config/local.env.mk.template config/local.env.mk
# config/local.env.mk を編集し、IMG / WEBHOOK_NN_IMG にレジストリアドレスを設定
```

このファイルは gitignore されており、`make` 実行時に `-include` で自動的に読み込まれます。設定済みであれば、以下のコマンドから `IMG=...` 引数を省略できます。

##### 3-3-4. gpu-direct-comm controller manager のデプロイ

```bash
# config/local.env.mk を設定済みなら IMG= は省略可
make docker-build IMG=<registry>/<project>/controller:<tag>
make docker-push IMG=<registry>/<project>/controller:<tag>
make deploy-baremetal IMG=<registry>/<project>/controller:<tag>
kubectl -n gpu-direct-comm-system rollout status deployment/gpu-direct-comm-controller-manager --timeout=120s
```

`make deploy-baremetal` は `config/overlays/baremetal/` の kustomize オーバーレイを使用し、`--etcd-endpoints` を kubeadm の Service CIDR アドレス（`10.96.200.53`）に設定します。内部で `kustomize edit set image controller=<IMG>` を実行し、`config/manager/kustomization.yaml` をその場で書き換えます。これは想定通りの動作で、コミットする必要はありません。

確認:

```bash
kubectl get pods -n gpu-direct-comm-system
# 期待値: gpu-direct-comm-controller-manager-... — Running, READY 1/1
```

##### 3-3-5. webhook-whereabouts-numanetwork のビルドとデプロイ

controller manager と異なり，このイメージには `docker-push`/`deploy` に相当する Make ターゲットがありません．`config/webhook-whereabouts-numanetwork/kustomization.yaml` は git に入っていません．`make ensure-webhook-nn-kustomization` で作り，`kustomize edit set image` でこれに `images:` トランスフォーマーを足します．

```bash
make docker-build-webhook-nn WEBHOOK_NN_IMG=<registry>/<project>/webhook-whereabouts-numanetwork:<tag>
docker push <registry>/<project>/webhook-whereabouts-numanetwork:<tag>
make kustomize ensure-webhook-nn-kustomization
(cd config/webhook-whereabouts-numanetwork && ../../bin/kustomize edit set image webhook-whereabouts-numanetwork=<registry>/<project>/webhook-whereabouts-numanetwork:<tag>)
kubectl apply -k config/webhook-whereabouts-numanetwork/
kubectl -n kube-system rollout status ds/webhook-whereabouts-numanetwork --timeout=60s
```

`config/manager/kustomization.yaml` の場合と同様，これは `config/webhook-whereabouts-numanetwork/kustomization.yaml` をその場で書き換えます．書き換えたファイルにはレジストリのアドレスが入るので，2 つのファイルは `.gitignore` に入れてあります．`git add -f` で git に入れないでください．

確認:

```bash
kubectl -n kube-system get pods -l app.kubernetes.io/name=webhook-whereabouts-numanetwork
# 期待値: DaemonSet がスケジュール可能な各ノードに1つずつ Pod — すべて Running, READY 1/1
```

##### 3-3-6. DRANET の BYODP webhook 連携設定

[ローカルクラスタ > 3-3-5. DRANET の BYODP webhook 連携設定](#3-3-5-dranet-の-byodp-webhook-連携設定) と同じですが、1点異なります: ベアメタルノードは `k3d image import` ではなくレジストリからイメージを pull します。固定された DRANET イメージがノードからアクセス可能なレジストリに存在することを確認してください:

```bash
# ノードが gcr.io から直接 pull できる場合:
kubectl -n kube-system patch ds dranet --type=json -p='[
  {"op":"replace","path":"/spec/template/spec/containers/0/image","value":"gcr.io/k8s-staging-networking/dranet:v1.3.0-29-g1b7c7e5"},
  {"op":"replace","path":"/spec/template/spec/dnsPolicy","value":"ClusterFirstWithHostNet"},
  {"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--profile-provider=webhook"},
  {"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--webhook-url=http://webhook-whereabouts-numanetwork.kube-system.svc:8443"}
]'
kubectl -n kube-system rollout status ds/dranet --timeout=90s
```

ノードが `gcr.io` に到達できない場合は、まずイメージをプライベートレジストリにミラーリングし（`docker pull` + `docker tag` + `docker push`）、上記のパッチでミラーリングしたイメージリファレンスを使用してください。

> ローカルクラスタと同様に、この固定タグを再利用する前に、公式 DRANET リリースに BYODP が含まれたか確認してください — 根拠と確認方法は[ローカルクラスタ > 3-3-5](#3-3-5-dranet-の-byodp-webhook-連携設定) を参照してください。

##### 3-3-7. CoreDNS etcd バックエンドのセットアップ

[ローカルクラスタ > 3-3-6. CoreDNS etcd バックエンドのセットアップ](#3-3-6-coredns-etcd-バックエンドのセットアップ) と同じ目的（`vertexdomain.local` ゾーンの名前解決）ですが、ベアメタル（kubeadm）環境では 2 点異なります：

1. **Service CIDR**: `etcd-coredns` Service の固定 ClusterIP（`10.43.200.53`）は k3s のデフォルト Service CIDR（`10.43.0.0/16`）向けです。kubeadm 環境の Service CIDR が異なる場合、`config/coredns-etcd/baremetal/patch-clusterip.yaml` で差し替えます
2. **CoreDNS 設定方法**: k3s は `coredns-custom` ConfigMap を Corefile に自動インポートしますが、kubeadm の CoreDNS はこの機能を持ちません。`coredns` ConfigMap の Corefile を直接編集します

ベアメタル用の kustomize overlay は `config/coredns-etcd/baremetal/` にあり、etcd のみをデプロイします（`coredns-custom` ConfigMap は含みません）。

環境の Service CIDR を確認し、patch ファイルの ClusterIP を合わせます：

```bash
# kubeadm クラスタの Service CIDR を確認
kubectl cluster-info dump | grep -m 1 service-cluster-ip-range
# 例: --service-cluster-ip-range=10.96.0.0/12
```

Service CIDR がデフォルト（`10.96.0.0/12`）と異なる場合、`config/coredns-etcd/baremetal/patch-clusterip.yaml` の `10.96.200.53` を環境の CIDR 内の空き IP に変更してください。

etcd をデプロイします：

```bash
kubectl apply -k config/coredns-etcd/baremetal/
kubectl -n kube-system wait --for=condition=Ready pod/etcd-coredns-0 --timeout=60s
```

CoreDNS の Corefile に `vertexdomain.local` ゾーンのサーバブロックを追記し、CoreDNS を再起動します。`ETCD_CLUSTER_IP` は `patch-clusterip.yaml` に設定した ClusterIP に合わせてください：

```bash
ETCD_CLUSTER_IP="10.96.200.53"   # patch-clusterip.yaml と同じ値

COREFILE=$(kubectl -n kube-system get cm coredns -o jsonpath='{.data.Corefile}')
kubectl -n kube-system create configmap coredns \
  --from-literal="Corefile=${COREFILE}
vertexdomain.local:53 {
    errors
    log
    etcd {
        path /skydns
        endpoint http://${ETCD_CLUSTER_IP}:2379
    }
}" --dry-run=client -o yaml | kubectl apply -f -

kubectl -n kube-system rollout restart deployment/coredns
kubectl -n kube-system rollout status deployment/coredns --timeout=60s
```

etcd が正常であること、CoreDNS が `vertexdomain.local` ゾーンを認識していることを確認します：

```bash
# etcd の正常性を確認
kubectl -n kube-system exec etcd-coredns-0 -- etcdctl endpoint health
# 期待値: 127.0.0.1:2379 is healthy: successfully committed proposal: took = ...
```

> ローカルクラスタと同様に、`emptyDir` ストレージを使用する単一インスタンスの etcd です — Pod 再起動時にデータは失われます。設計背景の詳細は[ローカルクラスタ > 3-3-6](#3-3-6-coredns-etcd-バックエンドのセットアップ) を参照してください。

### 4. スクリプト

#### 4-1. 構築スクリプト（試作）

> **試作**：初めて流すときは，先に `--check` を付けて（`make setup-baremetal-env-check`），何を変えるかを見てください．

[2. ワーカーノードのセットアップ](#2-ワーカーノードのセットアップ-1) と [3. クラスタのセットアップ](#3-クラスタのセットアップ-1) を，上から順にまとめて実行します．このガイドと違うところだけを直すので、構築済みのクラスタでは何も変えません。kubectl でクラスタを操作でき、各ワーカーノードに ssh できる開発機で、リポジトリのルートから流します。

```bash
# 何も変えずに、直すところだけを表示する
make setup-baremetal-env-check

# 直す
make setup-baremetal-env

# 2 章（各 GPU ワーカーノード）だけ，または 3 章（クラスタ）だけ
make setup-node-check     # make setup-node
make setup-cluster-check  # make setup-cluster
```

| スクリプト | 流れる場所 | 担う手順 |
|---|---|---|
| `hack/setup-baremetal-env.sh` | 開発機 | 下の 2 本を順に流す．上の `make` のターゲットの中身 |
| `hack/setup-node.sh` | 各 GPU ノード（`setup-baremetal-env.sh` が，ノードにファイルを置かずに `ssh -t` で sudo を付けて流す．sudo のパスワードはノードごとに聞かれる） | 2-1-1〜2-4-2 |
| `hack/setup-cluster.sh` | 開発機 | 3-1-1〜3-3-7 |

- **GPU ノード**: ResourceSlice に GPU（`gpu.nvidia.com`）を載せているノード。[4-2](#4-2-確認スクリプト) が確かめるノードと同じ。
- **入力**: 手で書くのは `config/local.env.mk`（[3-3-3](#3-3-3-イメージ用レジストリの準備) のレジストリ）だけです．DOCA-Host がまだ入っていないノードは，インターネットに出られる必要があります（[2-1-2](#2-1-2-doca-host)）．
- **飛ばす手順の決め方**: `hack/setup-node.sh` は，`hack/verify-node.sh`（[4-2](#4-2-確認スクリプト) のノードの部分）の判定で節ごとに済んでいるかを決め，通らない節だけを直す．置くファイル（netplan のファイル，VF を作るスクリプト，ユニット，`/etc/modprobe.d/nvidia.conf`）は，コメントの行を除いて比べるので，英語版と日本語版のどちらから写したものでも，変更なしと判定する．
- **再起動**: コールドリブートが要る手順（2-1-3 のファームウェア，2-2-2 の GRUB，2-3-1 のドライバ，2-3-5）は，まとめて行い，2-4 の前で 1 回だけ止まる．VF は再起動の後に作るためである．ノードを再起動してから，もう一度流す．
- **ドライバ（2-3-1）**: NVIDIA のドライバが prebuilt なら，DKMS 版に入れ替える．そのノードで GPU を使う Pod は動かなくなるので，`--check` で先に確かめる．
- **PF**: VF の PF は，各ノードの状態から決めます。[2-4-2](#2-4-2-vf-作成の再起動後の永続化) で有効にした `sriov-vf@<PF>.service` があればその PF、なければリンクが up の Mellanox の PF です。どちらでも 1 つに決まらないとき（2 つのポートのリンクが up など）は止まります。使う PF を選んで 2-4-1・2-4-2 を手で行い、もう一度流してください。
- **止まるところ**: 人が行う手順（再起動，BIOS（2-2-1 の ACS，2-3-4 の Resizable BAR），PF を選ぶこと，3-3-3 の `config/local.env.mk` の作成など）では，終了コード 3 で止まります．その手順を済ませてから、もう一度流してください。
- **Ethernet だけ**: 2-1-3 では，すべての Mellanox のカードを Ethernet モード（RoCE）にする．
- **表示**: 各行の頭に，✅（このガイドの状態になっている．何もしない），📝（変える予定．`--check` のとき），🔧（変えた），🛑（人の作業が要るので止まった）を付ける．`--check` では，📝 の行だけを見ればよい．クラスタ側は，`kubectl apply` の代わりに `kubectl diff` で差分を出し，イメージのビルドと push はしない．
- 結果は判定しないので、終わったら [4-2. 確認スクリプト](#4-2-確認スクリプト) を流してください。
- スクリプトはこのガイドのコマンドに合わせてあります．このガイドのコマンドを変えたときは，スクリプトと，`hack/verify-node.sh` の期待する値（構築スクリプトもこれを使う）も直してください．

#### 4-2. 確認スクリプト

[ローカルクラスタ > 4-1. 確認スクリプト](#4-1-確認スクリプト) と同じスクリプトを実行します。環境は自動判定されます:

```bash
make verify-setup
# または: ./hack/verify-setup.sh

# ベアメタルで，root が要るノードの判定（2-1-3 のファームウェア，2-2-1 の ACS）も行う
make verify-baremetal-env
```

ベアメタルでは `kubectl config current-context` のチェックが自動的にスキップされ，前提（1 章）とクラスタ（3 章）の間に，2 章の `[Worker nodes]` のチェック（2-1-1〜2-4-2）が加わります．ResourceSlice に GPU を載せているノードごとに `hack/verify-node.sh` を ssh で流し，結果を節ごとにまとめて示し，VF の node GUID をノードの間で比べます．ssh できないノードは ⚠️ で示し、失敗にはしません。そのときは，そのノードで `bash hack/verify-node.sh` を実行してください．

`make verify-setup` は，ノードのスクリプトをパスワードなしで流し，root が要る 2 つの判定を ⚠️ で示します．`make verify-baremetal-env`（`./hack/verify-setup.sh --env baremetal --sudo`）は，各ノードで root として流すので，その 2 つも判定します．sudo のパスワードはノードごとに聞かれます．ベアメタルの環境を確かめるときは，こちらを使ってください．

すべてのチェックが通ったら、統合 E2E テストで vertexDomain の全フロー（M1〜M6）を検証できます:

```bash
make test-e2e-full-baremetal
# または: ./hack/e2e-full-flow.sh --env baremetal
```

詳細は [CONTRIBUTING.ja.md](../CONTRIBUTING.ja.md#ベアメタルクラスタ) を参照してください。

---

## 補足

- k3d クラスタの設定はリポジトリルートの `k3d-config.yaml` にあります（ローカルクラスタのみ）。
- k3d は `~/.kube/config` を自動更新し、新しいクラスタに current context を切り替えます（設定内の `switchCurrentContext: true`）。
- [numaflow-dra-ansible](https://github.com/compsysg/numaflow-dra-ansible) は、ベアメタルクラスタにおけるクラスタ／GPU／DRA／Numaflow のプロビジョニングを自動化します。DRANET・whereabouts・gpu-direct-comm のコンポーネントはカバーしないため、ローカル・ベアメタルの両方で常に本ガイドの手順に沿って手動セットアップします。
