# 🗄️ SQLite 数据库设计（极简 MVP）

> 设计原则

* 一张核心表
* 不提前过度抽象
* 能直接支撑你现在的所有页面
* V0.2 / V1.0 可平滑扩展

---

## 一、数据库总览

### 当前版本（V0.1 MVP）

```
attacks   ← 唯一核心表
```

> ❌ 不做 user 表
> ❌ 不做 settings 表
> ❌ 不做 symptoms/triggers 关联表

---

## 二、核心表：attacks

### 表结构说明（人话版）

| 字段         | 用途           |
| ---------- | ------------ |
| id         | 每次头痛的唯一 ID   |
| start_time | 开始时间         |
| end_time   | 结束时间（可空）     |
| intensity  | 强度 1–10      |
| symptoms   | 症状（JSON 字符串） |
| triggers   | 诱因（JSON 字符串） |
| created_at | 创建时间         |
| updated_at | 更新时间         |

---

### 建表 SQL（直接用）

```sql
CREATE TABLE attacks (
  id TEXT PRIMARY KEY,
  start_time INTEGER NOT NULL,
  end_time INTEGER,
  intensity INTEGER NOT NULL CHECK (intensity BETWEEN 1 AND 10),
  symptoms TEXT,
  triggers TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
```

📌 说明

* 所有时间用 **Unix timestamp（秒 / 毫秒统一即可）**
* `symptoms / triggers` 用 JSON 字符串存（极简 & 灵活）

---

## 三、字段设计细节（为什么这么设计）

### 1️⃣ 为什么不拆 symptoms 表？

* MVP 不需要复杂统计
* JSON 足够：

```json
["恶心","怕光"]
```

* 后期要拆也不影响历史数据

---

### 2️⃣ 为什么 created_at / updated_at 必须有？

* 用于：

  * 排序
  * 后期分析
  * 数据同步（如果以后做）

---

## 四、常用 SQL 查询（你直接用）

---

### 1️⃣ 插入一次记录（QuickRecord）

```sql
INSERT INTO attacks (
  id,
  start_time,
  intensity,
  created_at,
  updated_at
) VALUES (?, ?, ?, ?, ?);
```

📌 QuickRecord 阶段 **只写这 5 个字段**

---

### 2️⃣ 获取最近一次头痛（首页）

```sql
SELECT *
FROM attacks
ORDER BY start_time DESC
LIMIT 1;
```

---

### 3️⃣ 获取本月记录次数（首页）

```sql
SELECT COUNT(*) as count
FROM attacks
WHERE start_time >= ? AND start_time < ?;
```

> `?` = 本月起始 / 下月起始时间戳

---

### 4️⃣ 获取历史列表（倒序）

```sql
SELECT *
FROM attacks
ORDER BY start_time DESC;
```

---

### 5️⃣ 更新一次记录（补充症状 / 结束）

```sql
UPDATE attacks
SET
  end_time = ?,
  symptoms = ?,
  triggers = ?,
  updated_at = ?
WHERE id = ?;
```

---

### 6️⃣ 删除一条记录（可选）

```sql
DELETE FROM attacks WHERE id = ?;
```

---

## 五、月度总结所需的最小查询集

### 1️⃣ 本月所有记录

```sql
SELECT *
FROM attacks
WHERE start_time >= ? AND start_time < ?;
```

---

### 2️⃣ 强度均值（可选）

```sql
SELECT AVG(intensity) as avg_intensity
FROM attacks
WHERE start_time >= ? AND start_time < ?;
```

---

### 3️⃣ 时间段统计（早 / 中 / 晚）

> 时间段逻辑在 Dart 里做即可，不用 SQL 复杂化。

---

## 六、Flutter 中的 Repository 示例（伪代码）

```dart
class AttackRepository {
  final Database db;

  Future<void> insertAttack(Attack attack) async {
    await db.insert(
      'attacks',
      {
        'id': attack.id,
        'start_time': attack.startTime.millisecondsSinceEpoch,
        'intensity': attack.intensity,
        'created_at': now,
        'updated_at': now,
      },
    );
  }

  Future<Attack?> getLastAttack() async {
    final result = await db.query(
      'attacks',
      orderBy: 'start_time DESC',
      limit: 1,
    );
    return result.isNotEmpty ? Attack.fromMap(result.first) : null;
  }
}
```

---

## 七、你现在这个数据库**已经能支撑的功能**

* ✅ 快速记录
* ✅ 首页状态
* ✅ 历史记录
* ✅ 月度总结（文字）
* ✅ 后期补充症状 / 诱因

---

## 八、未来升级时的“安全扩展路径”（记住即可）

### V0.2（可选）

* 新增字段：

  * `relief_level INTEGER`
  * `medication_used INTEGER`

### V1.0（可选）

* 拆 symptoms / triggers 为独立表
* 加 settings 表
* 云同步

**但你现在完全不用考虑。**

---

## 九、最后一句实话

> 这个数据库设计的成功标准不是“专业”，
> 而是：
> **半年后你回看，仍然不想重构。**

到这一步，你已经具备了**把这个 MVP 正式跑起来的全部技术要素**。
