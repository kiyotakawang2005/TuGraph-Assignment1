# TuGraph 图数据库实验报告

| 项目 | 信息 |
| --- | --- |
| 姓名 | 王永奇 |
| 学校 | 中央财经大学 |
| 班级 | 数据科学与大数据技术 23 级 |
| 作业 | 专业综合实践 · 作业一（TuGraph 图数据库实验） |

实验日期：2026年10月30日。环境为本机 Windows 11 家庭版中文版，Build 26200；采用 Docker Desktop + WSL 2，在本机完成部署、导入及浏览器查询。

## 一、安装部署与登录（对应第1项）

1. 检查本机环境：虚拟机监控程序已启用；起初未安装 WSL、Docker，指定的 Docker 程序和数据目录为空。检查安装包目录后未找到可复用安装包。
2. 通过微软官方 GitHub 下载 WSL 3.0.3 x64 MSI，核验 Microsoft 数字签名及官方发布 SHA256。管理员启用 `VirtualMachinePlatform`，返回 `RestartNeeded=False`；MSI 安装退出码为0。不安装 Ubuntu；本次最终 WSL 列表仅含 `docker-desktop`。
3. 下载 Docker 官方 Windows 安装包并验证 Docker Inc 数字签名。管理员运行安装程序，使用以下官方参数分别指定程序目录和 WSL 数据磁盘目录：

```powershell
Start-Process 'D:\Download\Installers\Docker\Docker Desktop Installer.exe' -Wait -ArgumentList 'install','--quiet','--accept-license','--backend=wsl-2','--no-windows-containers','--installation-dir=D:\Development\Docker\App','--wsl-default-data-root=D:\Development\Docker\Data'
```

安装退出码为0。实际程序 `D:\Development\Docker\App\Docker Desktop.exe` 存在；Docker 引擎实测版本29.9.2。实际磁盘为 `D:\Development\Docker\Data\disk\docker_data.vhdx` 及 `D:\Development\Docker\Data\main\ext4.vhdx`。命名卷中的数据库数据因此存储在指定 Docker 数据磁盘中。

4. 拉取官方镜像 `tugraph/tugraph-runtime-centos7:4.5.2`，实际摘要为 `sha256:b1b0ecc39a580a7cbdac7b4b7ce35f6a92f0981254d314bc1c0a50ca71d4df0d`。独立容器名为 `tugraph-assignment1`，卷为 `tugraph-assignment1-data`，只将7070、7687、9090端口绑定到本机127.0.0.1。复现命令见 [deploy.ps1](scripts/deploy.ps1)。本次先建立服务，暂停该新容器后离线导入独立图，再启动；没有覆盖已有数据库。
5. 打开本机 `http://127.0.0.1:7070`，使用 Bolt 地址 `bolt://127.0.0.1:7687` 登录。首次登录由使用者手动修改密码。以下为登录后的真实 TuGraph 图项目首页，显示作业图和数量；不展示密码。

![TuGraph 实际运行：01-login-home](screenshots/01-login-home.jpg)

官方依据：[Docker Windows 安装参数](https://docs.docker.com/desktop/setup/install/windows-install/)、[微软 WSL 安装选项](https://learn.microsoft.com/en-us/windows/wsl/basic-commands)、[TuGraph Docker 部署](https://tugraph-family.github.io/tugraph-db/zh/4.5.2/installation%26running/docker-deployment)。

## 二、建模、导入及验证（对应第2项）

原始 `person.csv`、`movie.csv` 和 `produce.csv` 保留在根目录。person和movie各跳过两行元信息，produce没有表头。使用现有 `D:\Development\Python\SchoolTasks\.venv\Scripts\python.exe`（Python 3.13.14）运行标准库脚本，未修改共享环境依赖。

编码检查：person无法严格UTF-8解码，GB18030可严格解码；movie和produce可严格UTF-8解码。`data/` 为无BOM的UTF-8导入副本，去除元信息后配置 `header:0`。部分源姓名含异常字符，按源值保留，没有依据猜测修复。编码选择以严格解码可行性为依据，不代表恢复了原始作者意图。

| 标签 | 方向/主键 | 属性声明 |
|---|---|---|
| person 顶点 | id主键，INT32 | name:STRING；born:INT32可选；poster_image:STRING可选 |
| movie 顶点 | id主键，INT32 | title、tagline:STRING；duration:INT32；summary、poster_image、rated:STRING可选 |
| produce 边 | person → movie | 无额外属性，使用源人物id和目标电影id连接 |

实际建模截图及数据库schema查询如下。可选性以数据库schema查询结果为准。

![TuGraph 实际运行：02-person-model](screenshots/02-person-model.jpg)

```cypher
CALL db.getVertexSchema('person');
```

![TuGraph 实际运行：05-person-schema](screenshots/05-person-schema.jpg)

```cypher
CALL db.getVertexSchema('movie');
```

![TuGraph 实际运行：06-movie-schema](screenshots/06-movie-schema.jpg)

```cypher
CALL db.getEdgeSchema('produce');
```

![TuGraph 实际运行：07-produce-schema](screenshots/07-produce-schema.jpg)

导入使用 [import.json](data/import.json)；声明两个顶点标签和一个边标签，person与movie以id建立主键，边列映射为 `SRC_ID`、`DST_ID`。实际命令为：

```text
lgraph_import -c /workspace/data/import.json -d /var/lib/lgraph/data -g assignment1 --overwrite false --continue_on_error false
```

导入程序退出码0，返回 `Import finished`。原始CSV检查结果为665个人物、54部电影、60条关系，主键唯一，60个关系对唯一，所有关系端点存在，INT32数据可解析；SHA256及详细检查记录见 [data_check.json](logs/data_check.json)。数据库实际验证如下，和文件检查一致。

```cypher
MATCH (n) RETURN label(n) AS label,count(n) AS count;
```

![TuGraph 实际运行：13-restored-vertices](screenshots/13-restored-vertices.jpg)

```cypher
MATCH ()-[r:produce]->() RETURN count(r) AS relations;
```

![TuGraph 实际运行：14-restored-relations](screenshots/14-restored-relations.jpg)

### 增删改查

先检查临时ID `2000000001`、`2000000002`，实际返回occupied=0。新增人物、电影和关系，读取时长100，修改时长为120，最终删除两个临时点和一条临时边。为获取完整可读截图，本次曾完整执行两轮相同临时实验，每轮都先确认ID空闲并在结束时清理恢复；未改动原始节点。

#### 空闲检查

```cypher
MATCH (n) WHERE n.id=2000000001 OR n.id=2000000002 RETURN count(n) AS occupied;
```

实际结果：occupied=0。

![TuGraph 实际运行：08-temp-check](screenshots/08-temp-check.jpg)

#### 新增

```cypher
CREATE (p:person {id:2000000001,name:'Assignment Temp Person',born:2000}), (m:movie {id:2000000002,title:'Assignment Temp Movie',tagline:'Temporary experiment',duration:100}), (p)-[:produce]->(m) RETURN p.id AS person_id,m.id AS movie_id,m.duration AS duration;
```

实际结果：person_id=2000000001；movie_id=2000000002；duration=100。

![TuGraph 实际运行：09-create](screenshots/09-create.jpg)

#### 读取

```cypher
MATCH (p:person {id:2000000001})-[:produce]->(m:movie {id:2000000002}) RETURN p.name AS name,m.title AS title,m.duration AS duration;
```

实际结果：Assignment Temp Person；Assignment Temp Movie；100。

![TuGraph 实际运行：10-read](screenshots/10-read.jpg)

#### 修改

```cypher
MATCH (m:movie {id:2000000002}) SET m.duration=120 RETURN m.id AS id,m.duration AS duration;
```

实际结果：id=2000000002；duration=120。

![TuGraph 实际运行：11-update](screenshots/11-update.jpg)

#### 删除

```cypher
MATCH (n) WHERE n.id=2000000001 OR n.id=2000000002 DETACH DELETE n;
```

实际结果：deleted 2 vertices, deleted 1 edges.。

![TuGraph 实际运行：12-delete](screenshots/12-delete.jpg)

删除后再次查询，实际为person=665、movie=54，总节点719，produce=60（见本节导入验证截图）。

## 三、自行设计聚合查询（对应第3项）

问题：参与制作至少两部不同电影的人物，其电影数、平均时长、最短与最长时长分别是多少？按人物id和姓名分组，先去重人物—电影组合，再按电影数降序排列；同数量按人物id升序。

```cypher
MATCH (p:person)-[:produce]->(m:movie)
WITH DISTINCT p.id AS person_id,p.name AS person_name,m.id AS movie_id,m.duration AS duration
WITH person_id,person_name,count(movie_id) AS movie_count,avg(duration) AS avg_duration,min(duration) AS min_duration,max(duration) AS max_duration
WHERE movie_count >= 2
RETURN person_id,person_name,movie_count,avg_duration,min_duration,max_duration
ORDER BY movie_count DESC,person_id ASC;
```

真实查询返回8行，以下时长单位为分钟；平均值展示至6位小数（截图保留数据库原值）：

| 人物id | 姓名 | 电影数 | 平均时长 | 最短 | 最长 |
|---:|---|---:|---:|---:|---:|
|665|Bob Weinstein|4|169|118|201|
|666|Harvey Weinstein|4|169|118|201|
|15|Joel Silver|3|134.333333|129|138|
|549|Christopher Nolan|3|155|148|165|
|664|Peter Jackson|3|186|178|201|
|491|Francis Ford Coppola|2|151|102|200|
|725|Gary Kurtz|2|122.5|121|124|
|728|George Lucas|2|122.5|121|124|

![TuGraph 实际运行：15-aggregation](screenshots/15-aggregation.jpg)

浏览器宽表右侧可能裁切，因此补充同一聚合的单列列表展示，列表顺序为 `[人物id,姓名,电影数,平均时长,最短时长,最长时长]`。该补充展示不排序，主查询及上表已按要求排序。

```cypher
MATCH (p:person)-[:produce]->(m:movie)
WITH DISTINCT p.id AS person_id,p.name AS person_name,m.id AS movie_id,m.duration AS duration
WITH person_id,person_name,count(movie_id) AS movie_count,avg(duration) AS avg_duration,min(duration) AS min_duration,max(duration) AS max_duration
WHERE movie_count >= 2
RETURN [person_id,person_name,movie_count,avg_duration,min_duration,max_duration] AS id_name_count_avg_min_max;
```

![TuGraph 实际运行：17-aggregation-compact](screenshots/17-aggregation-compact.jpg)

解释：DISTINCT先消除同一人物—电影组合的重复关系，避免计数和平均值被重复边放大；以id和姓名一起分组可以区分同名人物。Bob Weinstein对应《指环王》三部及《国王的演讲》，时长分别为201、178、179、118，因此电影数为4，平均时长 `(201+178+179+118)/4=169`，最短118、最长201。明细已在TuGraph中实际查询核验：

```cypher
MATCH (p:person {id:665})-[:produce]->(m:movie) RETURN DISTINCT m.id AS id,m.title AS title,m.duration AS duration ORDER BY id;
```

![TuGraph 实际运行：16-aggregate-detail](screenshots/16-aggregate-detail.jpg)

## 四、GitHub交付与复现（对应第4项）

公开仓库：[kiyotakawang2005/TuGraph-Assignment1](https://github.com/kiyotakawang2005/TuGraph-Assignment1)。本报告以仓库根目录README.md展示，图片使用仓库内相对路径，可直接点击查看原图。

复现材料：原始CSV、`data/`处理副本及导入配置、`scripts/check_data.py`校验脚本、`scripts/deploy.ps1`部署导入脚本、`scripts/queries.cypher`全部实测查询、`screenshots/`真实截图及`logs/`查询记录。安装辅助脚本一并保留。新环境先安装WSL与Docker，再运行check_data.py和deploy.ps1；已有本次容器时无需再次部署或导入，直接启动容器、登录并选择assignment1，逐条执行Cypher。CREATE前必须核对临时ID未占用。

本地安装日志和PROGRESS.md保留本机；密码、令牌、安装包、虚拟环境、数据库磁盘不纳入Git提交。学习通由本人提交本报告链接。
