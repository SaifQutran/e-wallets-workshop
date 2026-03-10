import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'ecommerce.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Create Users table
    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        email TEXT UNIQUE,
        phone TEXT,
        password TEXT
      )
    ''');

    // Create Products table
    await db.execute('''
      CREATE TABLE products(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        description TEXT,
        price REAL,
        image TEXT
      )
    ''');

    // Seed Data
    await _seedUsers(db);
    await _seedProducts(db);
  }

  Future<void> _seedUsers(Database db) async {
    await db.insert('users', {
      'name': 'مستخدم تجريبي',
      'email': 'test@test.com',
      'phone': '+967777123456',
      'password': 'password123'
    });
    await db.insert('users', {
      'name': 'أحمد علي',
      'email': 'ahmed@test.com',
      'phone': '+967733123456',
      'password': 'password123'
    });
  }

  Future<void> _seedProducts(Database db) async {
    final products = [
      {'name': 'لابتوب أبل ماك بوك', 'description': 'لابتوب 강력 وممتاز للأعمال والتصميم.', 'price': 1500000.0, 'image': 'https://cdn-icons-png.flaticon.com/512/3082/3082384.png'},
      {'name': 'هاتف سامسونج إس 24', 'description': 'أحدث هواتف سامسونج بكاميرا ممتازة.', 'price': 850000.0, 'image': 'https://cdn-icons-png.flaticon.com/512/2933/2933188.png'},
      {'name': 'سماعات بلوتوث سوني', 'description': 'عزل ضجيج ممتاز وصوت نقي.', 'price': 120000.0, 'image': 'https://cdn-icons-png.flaticon.com/512/3082/3082390.png'},
      {'name': 'شاشة شاومي 4K', 'description': 'شاشة ذكية بحجم 55 بوصة.', 'price': 300000.0, 'image': 'https://cdn-icons-png.flaticon.com/512/3082/3082394.png'},
      {'name': 'ساعة آبل الذكية', 'description': 'تتبع الرياضة والنبضات بزيادة دقيقة.', 'price': 180000.0, 'image': 'https://cdn-icons-png.flaticon.com/512/10008/10008985.png'},
      {'name': 'كاميرا كانون احترافية', 'description': 'للتصوير الفوتوغرافي والفيديو بوضوح عالي.', 'price': 450000.0, 'image': 'https://cdn-icons-png.flaticon.com/512/3082/3082386.png'},
      {'name': 'ماوس لاسلكي لوجيتك', 'description': 'مريح لليد وسريع الاستجابة.', 'price': 35000.0, 'image': 'https://cdn-icons-png.flaticon.com/512/3082/3082389.png'},
      {'name': 'لوحة مفاتيح ميكانيكية', 'description': 'للكتابة السريعة والألعاب.', 'price': 60000.0, 'image': 'https://cdn-icons-png.flaticon.com/512/3082/3082387.png'},
      {'name': 'حقيبة لابتوب', 'description': 'مقاومة للماء ومبطنة لحماية الجهاز.', 'price': 25000.0, 'image': 'https://cdn-icons-png.flaticon.com/512/3082/3082388.png'},
      {'name': 'شاحن متنقل انكر', 'description': 'سعة 20000 مللي أمبير وشحن سريع.', 'price': 40000.0, 'image': 'https://cdn-icons-png.flaticon.com/512/3082/3082400.png'},
    ];

    for (var product in products) {
      await db.insert('products', product);
    }
  }

  // User Operations
  Future<Map<String, dynamic>?> login(String email, String password) async {
    final db = await database;
    final List<Map<String, dynamic>> users = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
    );
    if (users.isNotEmpty) return users.first;
    return null;
  }

  Future<int> register(Map<String, dynamic> user) async {
    final db = await database;
    try {
      return await db.insert('users', user);
    } catch (e) {
      return -1; // e.g. duplicate email
    }
  }

  // Product Operations
  Future<List<Map<String, dynamic>>> getProducts({String query = ""}) async {
    final db = await database;
    if (query.isEmpty) {
      return await db.query('products');
    } else {
      return await db.query(
        'products',
        where: 'name LIKE ? OR description LIKE ?',
        whereArgs: ['%$query%', '%$query%'],
      );
    }
  }
}
