# 🧩 Flutter + sqflite 初始化 & Migration（V0.1 → V0.2 可扩展）

---

## 一、依赖安装（最小集）

### pubspec.yaml

```yaml
dependencies:
  flutter:
    sdk: flutter
  sqflite: ^2.3.0
  path: ^1.9.0
  uuid: ^4.4.0
```

> ❌ 不用 drift
> ❌ 不用 floor
> ✅ sqflite 足够透明、可控

---

## 二、数据库版本规划（非常重要）

我们从一开始就**引入版本号**，哪怕 V0.1 只有一张表。

```dart
const int dbVersion = 1;
const String dbName = 'headcare.db';
```

> 以后升级：

* V0.2 → version = 2
* V1.0 → version = 3

---

## 三、Database Helper（核心文件）

### 📄 lib/data/database_helper.dart

```dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'headcare.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(_createAttacksTable);
  }

  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // 预留，后面讲
  }
}
```

---

## 四、建表 SQL（V0.1）

### 📄 lib/data/migrations.dart（可选独立）

```dart
const String _createAttacksTable = '''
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
''';
```

然后在 `DatabaseHelper` 中引入：

```dart
import 'migrations.dart';
```

---

## 五、Repository 层（连接 UI 和 DB）

### 📄 lib/data/attack_repository.dart

```dart
import 'database_helper.dart';
import '../models/attack.dart';

class AttackRepository {
  final _dbHelper = DatabaseHelper.instance;

  Future<void> insertAttack(Attack attack) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().millisecondsSinceEpoch;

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

  Future<List<Attack>> getAllAttacks() async {
    final db = await _dbHelper.database;
    final result = await db.query(
      'attacks',
      orderBy: 'start_time DESC',
    );

    return result.map((e) => Attack.fromMap(e)).toList();
  }

  Future<Attack?> getLastAttack() async {
    final db = await _dbHelper.database;
    final result = await db.query(
      'attacks',
      orderBy: 'start_time DESC',
      limit: 1,
    );

    if (result.isEmpty) return null;
    return Attack.fromMap(result.first);
  }

  Future<int> getMonthCount(DateTime monthStart, DateTime monthEnd) async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) as count
      FROM attacks
      WHERE start_time >= ? AND start_time < ?
      ''',
      [
        monthStart.millisecondsSinceEpoch,
        monthEnd.millisecondsSinceEpoch,
      ],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }
}
```

---

## 六、Model 映射（Attack.fromMap）

### 📄 lib/models/attack.dart

```dart
class Attack {
  final String id;
  final DateTime startTime;
  final DateTime? endTime;
  final int intensity;
  final List<String>? symptoms;
  final List<String>? triggers;

  Attack({
    required this.id,
    required this.startTime,
    required this.intensity,
    this.endTime,
    this.symptoms,
    this.triggers,
  });

  factory Attack.fromMap(Map<String, dynamic> map) {
    return Attack(
      id: map['id'],
      startTime: DateTime.fromMillisecondsSinceEpoch(map['start_time']),
      endTime: map['end_time'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['end_time'])
          : null,
      intensity: map['intensity'],
      symptoms: map['symptoms'] != null
          ? List<String>.from(jsonDecode(map['symptoms']))
          : null,
      triggers: map['triggers'] != null
          ? List<String>.from(jsonDecode(map['triggers']))
          : null,
    );
  }
}
```

> ⚠️ 记得 `import 'dart:convert';`

---

## 七、Migration 示例（V0.2 怎么加字段）

假设 V0.2 要加：

* `medication_used INTEGER`
* `relief_level INTEGER`

### 1️⃣ 提升版本号

```dart
version: 2,
```

---

### 2️⃣ 写 onUpgrade

```dart
Future<void> _onUpgrade(
  Database db,
  int oldVersion,
  int newVersion,
) async {
  if (oldVersion < 2) {
    await db.execute(
      'ALTER TABLE attacks ADD COLUMN medication_used INTEGER;',
    );
    await db.execute(
      'ALTER TABLE attacks ADD COLUMN relief_level INTEGER;',
    );
  }
}
```

> ✔ SQLite 允许 ADD COLUMN
> ❌ 不支持 DROP COLUMN（所以我们早期设计要稳）

---

## 八、App 启动时数据库生命周期

### main.dart

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.database;
  runApp(MyApp());
}
```

> 保证 DB 在 UI 前初始化完成

---

## 九、你现在“已经拥有”的能力

到这一步，你已经：

* ✅ 有稳定的本地数据库
* ✅ 有清晰的 migration 路径
* ✅ UI ↔ DB 数据流是干净的
* ✅ 不会在 V0.2 / V1.0 重构炸掉
