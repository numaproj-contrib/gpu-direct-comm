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
    - [0-2. 必要なツール](#0-2-必要なツール)
  - [1. 前提環境（クラスタ・GPU・DRA・Numaflow）](#1-前提環境クラスタgpudranumaflow)
  - [2. ワーカーノードのセットアップ](#2-ワーカーノードのセットアップ-1)
    - [2-1. NIC](#2-1-nic)
      - [2-1-1. RDMA 対応 NIC が認識されていることを確認する](#2-1-1-rdma-対応-nic-が認識されていることを確認する)
      - [2-1-2. ポートモードの確認](#2-1-2-ポートモードの確認)
      - [2-1-3. リンク状態の確認](#2-1-3-リンク状態の確認)
      - [2-1-4. VF の作成状況の確認](#2-1-4-vf-の作成状況の確認)
      - [2-1-5. ポートモードの変更 と VFの有効化](#2-1-5-ポートモードの変更-と-vfの有効化)
    - [2-4. SR-IOV の VF](#2-4-sr-iov-の-vf)
      - [2-4-1. VFの作成](#2-4-1-vfの作成)
      - [2-4-2. VF 作成の再起動後の永続化](#2-4-2-vf-作成の再起動後の永続化)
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
| NVIDIA/Mellanox | ConnectX-6 以降 | `mlx5_core`（OFED） | RoCE v2（Ethernet 接続時）/ ネイティブ IB RDMA（InfiniBand 接続時） | GPUDirect RDMA の検証実績あり。VPI カードはポートモードの切り替えが必要な場合あり（[2-1-2. ポートモードの確認](#2-1-2-ポートモードの確認) 参照） |
| Intel | E810 | `ice` + `irdma` | RoCE v2 | GPUDirect RDMA の対応は限定的 |

> ポートモードはスイッチの種類と一致させる必要があります（Ethernet スイッチ → Ethernet モード / RoCE v2、InfiniBand スイッチ → InfiniBand モード / ネイティブ IB RDMA）。詳細は [2-1-2. ポートモードの確認](#2-1-2-ポートモードの確認) を参照してください。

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


##### 2-1-1. RDMA 対応 NIC が認識されていることを確認する

ワーカーノードに SSH でログインし、Mellanox/NVIDIA NIC が PCI バス上で認識されていることを確認します：

```bash
lspci | grep -i mellanox
# 出力例:
#   6a:00.0 Infiniband controller: Mellanox Technologies MT28908 Family [ConnectX-6]
#   6a:00.1 Infiniband controller: Mellanox Technologies MT28908 Family [ConnectX-6]
```

出力がない場合、NIC が物理的に装着されていないか、ドライバがロードされていない可能性があります。

##### 2-1-2. ポートモードの確認

ConnectX VPI カードのポートはデフォルトで **InfiniBand モード** になっています。必要なモードは NIC が接続されているケーブルやスイッチの種類によって決まります：

| 接続先スイッチ | 必要なポートモード | RDMA プロトコル |
|--------------|------------------|---------------|
| InfiniBand スイッチ | InfiniBand（デフォルト） | ネイティブ IB RDMA |
| Ethernet スイッチ | Ethernet | RoCE v2 |


```bash
# mstflint が未インストールの場合（mstconfig コマンドを提供する）
sudo apt install -y mstflint

# 各ポートの物理リンクのモードを確認
PCI_ADDR=$(lspci | grep -i mellanox | head -1 | awk '{print $1}')
sudo mstconfig -d 0000:${PCI_ADDR} query | grep LINK_TYPE
# 出力例:
#   LINK_TYPE_P1                        IB(1)
#   LINK_TYPE_P2                        IB(1)
```

得られたポートモードが想定のもの通りであるかを確認してください．そうでない場合は後ほど変更します．

##### 2-1-3. リンク状態の確認

**どの物理ポートにケーブルが接続されているかを確認します。** デュアルポートカードは 2 つの独立した PF を持ちます — リンクのあるポートのみを VF 作成に使用します。

前ステップで確認したポートモードごとに確認方法が異なります．

| ポートモード | 代表的なインターフェース名 | 確認場所 |
|------------|------------------------|---------|
| Ethernet | `enp<bus>s<slot>f<func>np<port>` | `/sys/class/net/` |
| InfiniBand | `ib0`, `ib1`（IPoIB） | `/sys/class/net/` |
| InfiniBand（RDMA デバイス） | `mlx5_0`, `mlx5_1` | `/sys/class/infiniband/` |

**Ethernet モード** の場合（`lspci` で既に "Ethernet controller" と表示されている場合）、sysfs でリンク状態を確認します：

```bash
for PCI_ADDR in $(lspci | grep -i mellanox | awk '{print $1}'); do
  IFACE=$(ls -l /sys/class/net/ | grep "${PCI_ADDR}" | awk '{print $9}')
  echo "${IFACE}: $(cat /sys/class/net/${IFACE}/operstate)"
done
# 出力例:
#   enp101s0f0np0: up
#   enp101s0f1np1: down
```

**InfiniBand モード** の場合、RDMA デバイス経由で確認します：

```bash
for PCI_ADDR in $(ls /sys/class/infiniband/); do
  STATE=$(cat /sys/class/infiniband/${PCI_ADDR}/ports/1/state)
  echo "${PCI_ADDR}: ${STATE}"
done
# 出力例:
#   mlx5_0: 4: ACTIVE     ← ケーブル接続済み
#   mlx5_1: 1: DOWN       ← 未接続
```

リンクがあった方のポートのインタフェース名を覚えてください — 後の VF 作成状況の確認と作成で使用します。

##### 2-1-4. VF の作成状況の確認

```bash
IFACE="<your-pf-name>"   # 例: enp4s0f0np0（Ethernet）または ib0（InfiniBand）

# ファームウェアで SR-IOV が有効になっていることを確認
cat /sys/class/net/${IFACE}/device/sriov_totalvfs
# 期待値: 8（ステップ 5 で設定した NUM_OF_VFS の値）
```

ここでsriov_totalvfsがない場合は，ファームウェアレベルでSR-IOVが有効になっていないので，次ステップで有効化してください．

##### 2-1-5. ポートモードの変更 と VFの有効化

**ファームウェア設定の適用。** ポートモードの切り替えと SR-IOV の有効化はどちらもファームウェアレベルの設定でリブートが必要なため、一括で実行します

1 回の `mstconfig` コマンドでまとめて適用します。リンクアップされているポートのアドレスに対して，いずれかを実行してください：

```bash
# head -1 or -2
PCI_ADDR=$(lspci | grep -i mellanox | head -1 | awk '{print $1}')

# ポートモードの変更
# lspciの出力結果に応じて，Ethernetに変更する場合はETHを，InfiniBandに変更する場合はIBを代入して実行
sudo mstconfig -d 0000:${PCI_ADDR} set  LINK_TYPE_P1=ETH LINK_TYPE_P2=ETH

# SR-IOVの有効化
# 前ステップ4でSR-IOVが有効化されていなかった場合は，こちらを実行
# SR-IOV を有効化し、VF の最大数を設定（8 あれば E2E テストには十分）
sudo mstconfig -d 0000:${PCI_ADDR} set SRIOV_EN=1 NUM_OF_VFS=8 LINK_TYPE_P1=ETH LINK_TYPE_P2=ETH

# ファームウェア設定の反映にはリブートが必要
sudo reboot
```

リブート後の確認：
- `lspci | grep -i mellanox` で **"Ethernet controller"** と表示されること（モードを切り替えた場合）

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

`make verify-setup`（[4-2. 確認スクリプト](#4-2-確認スクリプト)）は、同じことを全ワーカーノードで確かめ、ノードの間で node GUID が重ならないことも、`[2-4-1]` の行で判定する。各ノードで `hack/verify-node-vf.sh` を ssh で流すので、実行する場所から各ワーカーノードに、パスワードなしで ssh できる必要がある。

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

`make verify-setup` は、`ExecStart` と `is-enabled` を全ワーカーノードで確かめ、`[2-4-2]` の行で判定する。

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

> **試作**：まだ実機のクラスタで流して確かめていません。初めて流すときは、先に `--check` を付けて、何を変えるかを見てください。

[2. gpu-direct-comm 固有のセットアップ](#3-クラスタのセットアップ-1) を、上から順にまとめて実行します。このガイドと違うところだけを直すので、構築済みのクラスタでは何も変えません。kubectl でクラスタを操作でき、各ワーカーノードに ssh できる開発機で、リポジトリのルートから流します。

```bash
# 何も変えずに、直すところだけを表示する
make setup-baremetal-check

# 直す
make setup-baremetal
```

| スクリプト | 流れる場所 | 担う手順 |
|---|---|---|
| `hack/setup-baremetal.sh` | 開発機 | 下の 2 本を順に流す。`make setup-baremetal` の中身 |
| `hack/setup-node-vf.sh` | 各 GPU ノード（`setup-baremetal.sh` が，ノードにファイルを置かずに `ssh -t` で sudo を付けて流す．sudo のパスワードはノードごとに聞かれる） | 2-1 |
| `hack/setup-cluster.sh` | 開発機 | 3-1-1〜3-3-7 |

- **GPU ノード**: ResourceSlice に GPU（`gpu.nvidia.com`）を載せているノード。[4-2](#4-2-確認スクリプト) が確かめるノードと同じ。
- **入力**: 手で書くのは `config/local.env.mk`（[3-3-3](#3-3-3-イメージ用レジストリの準備) のレジストリ）だけです。
- **PF**: 各ノードで、ノードの状態から決めます。[2-4-2](#2-4-2-vf-作成の再起動後の永続化) で有効にした `sriov-vf@<PF>.service` があればその PF、なければリンクが up の Mellanox の PF です。どちらでも 1 つに決まらないとき（2 つのポートのリンクが up など）は止まります。使う PF を選んで 2-4-1・2-4-2 を手で行い、もう一度流してください。
- **止まるところ**: 人が行う手順（2-1-5 のファームウェアの変更の後の再起動、PF を選ぶこと、3-3-3 の `config/local.env.mk` の作成など）では、終了コード 3 で止まります。その手順を済ませてから、もう一度流してください。
- **`--check`**: ノード側は、変える操作の代わりに「would …」の行を出します。クラスタ側は、`kubectl apply` の代わりに `kubectl diff` で差分を出し、イメージのビルドと push はしません。
- 結果は判定しないので、終わったら [4-2. 確認スクリプト](#4-2-確認スクリプト) を流してください。
- スクリプトはこのガイドのコマンドに合わせてあります。このガイドのコマンドを変えたときは、スクリプトも直してください。

#### 4-2. 確認スクリプト

[ローカルクラスタ > 4-1. 確認スクリプト](#4-1-確認スクリプト) と同じスクリプトを実行します。環境は自動判定されます:

```bash
make verify-setup
# または: ./hack/verify-setup.sh
```

ベアメタルでは `kubectl config current-context` のチェックが自動的にスキップされ、`[SR-IOV VF]` のチェック（[2-4-1](#2-4-1-vfの作成)・[2-4-2](#2-4-2-vf-作成の再起動後の永続化)）が加わります。ResourceSlice に GPU を載せているノードごとに、`hack/verify-node-vf.sh` を ssh で流します。ssh できないノードは ⚠️ で示し、失敗にはしません。そのときは、そのノードで `ssh <ノード> 'bash -s' < hack/verify-node-vf.sh` を実行してください。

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
