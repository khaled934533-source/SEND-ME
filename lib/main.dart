import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_config.dart';
import 'firebase_options.dart';
import 'services/chat_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (firebaseEnabled) {
    if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.windows) {
      // Android client configuration is currently shared with the Windows build.
      await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      // iOS reads its Firebase configuration from Runner/GoogleService-Info.plist.
      await Firebase.initializeApp();
    }
  }
  runApp(const SendMeApp());
}

class SendMeApp extends StatelessWidget {
  const SendMeApp({super.key, this.homeOverride});

  final Widget? homeOverride;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: appName,
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB)),
      scaffoldBackgroundColor: const Color(0xFFF5F7FB),
    ),
    home: homeOverride ??
        ((defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.iOS)
            ? const AuthGate()
            : const UnsupportedPlatformPage()),
  );
}

class UnsupportedPlatformPage extends StatelessWidget {
  const UnsupportedPlatformPage({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(child: Padding(
      padding: EdgeInsets.all(24),
      child: Text('ربط Firebase مفعّل حالياً على Android. إعداد Windows قادم لاحقاً.',
        textAlign: TextAlign.center),
    )),
  );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        return ErrorPage(message: 'تعذر التحقق من الحساب: ' + snapshot.error.toString());
      }
      final user = snapshot.data;
      return user == null ? const AuthPage() : ChatListPage(user: user);
    },
  );
}

class ErrorPage extends StatelessWidget {
  const ErrorPage({super.key, required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    )),
  );
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool registering = false;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() { busy = true; error = null; });
    try {
      final auth = FirebaseAuth.instance;
      final email = emailController.text.trim().toLowerCase();
      if (registering) {
        final result = await auth.createUserWithEmailAndPassword(
          email: email, password: passwordController.text);
        final name = nameController.text.trim();
        await FirebaseFirestore.instance.collection('users').doc(result.user!.uid).set({
          'uid': result.user!.uid,
          'email': email,
          'displayName': name,
          'createdAt': FieldValue.serverTimestamp(),
        });
        await result.user!.updateDisplayName(name);
      } else {
        await auth.signInWithEmailAndPassword(
          email: email, password: passwordController.text);
      }
    } on FirebaseAuthException catch (e) {
      setState(() => error = switch (e.code) {
        'email-already-in-use' => 'هذا البريد مسجل مسبقاً.',
        'invalid-email' => 'البريد الإلكتروني غير صحيح.',
        'weak-password' => 'كلمة المرور يجب أن تكون 6 أحرف على الأقل.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'البريد أو كلمة المرور غير صحيحة.',
        'network-request-failed' => 'تحقق من اتصال الإنترنت.',
        'operation-not-allowed' => 'فعّل Email/Password من Firebase Authentication.',
        _ => e.message ?? ('تعذر تسجيل الدخول: ' + e.code),
      });
    } on FirebaseException catch (e) {
      setState(() => error = 'Firebase: ' + (e.message ?? e.code));
    } catch (e) {
      setState(() => error = 'حدث خطأ: ' + e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Card(color: Colors.white, elevation: 0, child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(key: formKey, child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.forum_rounded, size: 54, color: Color(0xFF2563EB)),
              const SizedBox(height: 12),
              const Text('SEND ME', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(registering ? 'إنشاء حساب جديد' : 'سجّل الدخول للمتابعة',
                textAlign: TextAlign.center),
              const SizedBox(height: 24),
              if (registering) ...[
                TextFormField(controller: nameController,
                  decoration: const InputDecoration(labelText: 'الاسم', prefixIcon: Icon(Icons.person_outline)),
                  validator: (v) => v == null || v.trim().isEmpty ? 'اكتب اسمك' : null),
                const SizedBox(height: 12),
              ],
              TextFormField(controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.email_outlined)),
                validator: (v) => v == null || !v.contains('@') ? 'أدخل بريداً صحيحاً' : null),
              const SizedBox(height: 12),
              TextFormField(controller: passwordController, obscureText: true,
                decoration: const InputDecoration(labelText: 'كلمة المرور', prefixIcon: Icon(Icons.lock_outline)),
                validator: (v) => v == null || v.length < 6 ? '6 أحرف على الأقل' : null),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
              ],
              const SizedBox(height: 20),
              FilledButton(onPressed: busy ? null : submit,
                child: busy ? const SizedBox(width: 20, height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(registering ? 'إنشاء الحساب' : 'تسجيل الدخول')),
              TextButton(
                onPressed: busy ? null : () => setState(() { registering = !registering; error = null; }),
                child: Text(registering ? 'لديك حساب؟ سجّل الدخول' : 'ليس لديك حساب؟ أنشئ حساباً')),
            ],
          )),
        )),
      ),
    )),
  );
}

class ChatListPage extends StatelessWidget {
  const ChatListPage({super.key, required this.user});
  final User user;

  Future<void> newChat(BuildContext context) async {
    final controller = TextEditingController();
    final email = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('محادثة جديدة'),
        content: TextField(controller: controller, keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(hintText: 'بريد الشخص الآخر')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('بحث')),
        ],
      ),
    );
    controller.dispose();
    if (email == null || email.isEmpty || !context.mounted) return;
    try {
      final result = await FirebaseFirestore.instance.collection('users')
        .where('email', isEqualTo: email.toLowerCase()).limit(1).get();
      if (result.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لم نعثر على حساب بهذا البريد. اطلب منه التسجيل أولاً.')));
        return;
      }
      final other = result.docs.first;
      if (other.id == user.uid) {
        await openSelfChat(context);
        return;
      }
      final id = await ChatService().createDirectChat(
        currentUid: user.uid, otherUid: other.id);
      if (!context.mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => ConversationPage(
        chatId: id, title: (other.data()['displayName'] as String?) ?? email)));
    } on FirebaseException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إنشاء المحادثة: ' + (e.message ?? e.code))));
    }
  }

  Future<void> openSelfChat(BuildContext context) async {
    try {
      final id = await ChatService().createSelfChat(uid: user.uid);
      if (!context.mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) =>
        ConversationPage(chatId: id, title: 'أنت')));
    } on FirebaseException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر فتح محادثتك: ' + (e.message ?? e.code))));
    }
  }

  Future<void> createEmptyGroup(BuildContext context) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إنشاء مجموعة'),
        content: TextField(controller: controller, autofocus: true,
          decoration: const InputDecoration(labelText: 'اسم المجموعة')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('إنشاء')),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || !context.mounted) return;
    try {
      final id = await ChatService().createGroup(name: name, creatorUid: user.uid);
      if (!context.mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) =>
        ConversationPage(chatId: id, title: name)));
    } on FirebaseException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إنشاء المجموعة: ' + (e.message ?? e.code))));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('SEND ME', style: TextStyle(fontWeight: FontWeight.w800)),
      actions: [
        IconButton(tooltip: 'محادثة جديدة', onPressed: () => newChat(context),
          icon: const Icon(Icons.add_comment_outlined)),
        IconButton(tooltip: 'مجموعة جديدة', onPressed: () => createEmptyGroup(context),
          icon: const Icon(Icons.group_add_outlined)),
        IconButton(tooltip: 'راسل نفسك', onPressed: () => openSelfChat(context),
          icon: const Icon(Icons.person_pin_circle_outlined)),
        IconButton(tooltip: 'الإعدادات والملف الشخصي',
          onPressed: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => ProfileSettingsPage(user: user))),
          icon: const Icon(Icons.settings_outlined)),
        IconButton(tooltip: 'تسجيل الخروج', onPressed: () => FirebaseAuth.instance.signOut(),
          icon: const Icon(Icons.logout)),
      ]),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: ChatService().watchUserChats(user.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('خطأ في تحميل المحادثات: ' + snapshot.error.toString()));
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = [...?snapshot.data?.docs];
        docs.sort((a, b) {
          final av = a.data()['updatedAt'];
          final bv = b.data()['updatedAt'];
          final at = av is Timestamp ? av.millisecondsSinceEpoch : 0;
          final bt = bv is Timestamp ? bv.millisecondsSinceEpoch : 0;
          return bt.compareTo(at);
        });
        if (docs.isEmpty) return const Center(child: Text('لا توجد محادثات بعد. اضغط + لبدء محادثة.'));
        return ListView.separated(
          itemCount: docs.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            final members = List<String>.from(data['members'] ?? []);
            final type = data['type'] as String? ?? 'direct';
            final last = data['lastMessage'] as String? ?? '';
            if (type == 'self' || (members.length == 1 && members.first == user.uid)) {
              const name = 'أنت';
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                title: const Text(name, style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(last.isEmpty ? 'مساحة خاصة بملاحظاتك ورسائلك' : last,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => ConversationPage(chatId: doc.id, title: name))),
              );
            }
            if (type == 'group') {
              final name = data['name'] as String? ?? 'مجموعة';
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.groups_outlined)),
                title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(last.isEmpty ? 'مجموعة جديدة' : last,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => ConversationPage(chatId: doc.id, title: name))),
              );
            }
            final otherUid = members.firstWhere((id) => id != user.uid, orElse: () => '');
            return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              future: FirebaseFirestore.instance.collection('users').doc(otherUid).get(),
              builder: (context, person) {
                final personData = person.data?.data() ?? {};
                final name = personData['displayName'] as String? ?? 'محادثة';
                final photoUrl = personData['photoUrl'] as String? ?? '';
                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: photoUrl.isEmpty ? null : NetworkImage(photoUrl),
                    child: photoUrl.isEmpty ? Text(name.isEmpty ? '?' : name.characters.first) : null),
                  title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(last.isEmpty ? 'ابدأ المحادثة' : last,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => ConversationPage(chatId: doc.id, title: name))),
                );
              },
            );
          },
        );
      },
    ),
  );
}


class ProfileSettingsPage extends StatefulWidget {
  const ProfileSettingsPage({super.key, required this.user});
  final User user;

  @override
  State<ProfileSettingsPage> createState() => _ProfileSettingsPageState();
}

class _ProfileSettingsPageState extends State<ProfileSettingsPage> {
  final nameController = TextEditingController();
  final bioController = TextEditingController();
  final picker = ImagePicker();
  bool initialized = false;
  bool saving = false;
  bool uploading = false;
  String? error;

  @override
  void dispose() {
    nameController.dispose();
    bioController.dispose();
    super.dispose();
  }

  Future<void> saveProfile() async {
    final name = nameController.text.trim();
    final bio = bioController.text.trim();
    if (name.isEmpty) {
      setState(() => error = 'اكتب اسمك أولاً.');
      return;
    }
    if (name.length > 40 || bio.length > 160) {
      setState(() => error = 'الاسم بحد أقصى 40 حرفاً والنبذة 160 حرفاً.');
      return;
    }
    setState(() { saving = true; error = null; });
    try {
      await FirebaseFirestore.instance.collection('users').doc(widget.user.uid).set({
        'uid': widget.user.uid,
        'email': widget.user.email ?? '',
        'displayName': name,
        'bio': bio,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await widget.user.updateDisplayName(name);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ الملف الشخصي.')));
      }
    } on FirebaseException catch (e) {
      setState(() => error = 'تعذر حفظ البيانات: ' + (e.message ?? e.code));
    } catch (e) {
      setState(() => error = 'حدث خطأ: ' + e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> changePhoto() async {
    try {
      final picked = await picker.pickImage(
        source: ImageSource.gallery, imageQuality: 82, maxWidth: 1200);
      if (picked == null) return;
      setState(() { uploading = true; error = null; });
      final bytes = await picked.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        setState(() => error = 'حجم الصورة كبير. اختر صورة أقل من 5 MB.');
        return;
      }
      final ref = FirebaseStorage.instance
          .ref().child('profile_photos').child(widget.user.uid).child('avatar.jpg');
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      final url = await ref.getDownloadURL();
      await FirebaseFirestore.instance.collection('users').doc(widget.user.uid).set({
        'photoUrl': url,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديث الصورة الشخصية.')));
      }
    } on FirebaseException catch (e) {
      setState(() => error = 'تعذر رفع الصورة. تأكد من تفعيل Firebase Storage ونشر قواعده: ' + (e.message ?? e.code));
    } catch (e) {
      setState(() => error = 'تعذر اختيار الصورة: ' + e.toString());
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الإعدادات والملف الشخصي')),
    body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users')
          .doc(widget.user.uid).snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? {};
        if (!initialized && snapshot.hasData) {
          nameController.text = (data['displayName'] as String?) ?? widget.user.displayName ?? '';
          bioController.text = (data['bio'] as String?) ?? '';
          initialized = true;
        }
        final photoUrl = data['photoUrl'] as String? ?? '';
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 12),
            Center(child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 58,
                  backgroundColor: const Color(0xFFE5EDFF),
                  backgroundImage: photoUrl.isEmpty ? null : NetworkImage(photoUrl),
                  child: photoUrl.isEmpty
                      ? const Icon(Icons.person, size: 58, color: Color(0xFF2563EB))
                      : null,
                ),
                Material(
                  color: const Color(0xFF2563EB),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'تغيير الصورة',
                    onPressed: uploading ? null : changePhoto,
                    icon: uploading
                        ? const SizedBox(width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.camera_alt_outlined, color: Colors.white),
                  ),
                ),
              ],
            )),
            const SizedBox(height: 10),
            const Text('صورتك الشخصية', textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 28),
            TextField(
              controller: nameController,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: 'الاسم',
                prefixIcon: Icon(Icons.person_outline),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bioController,
              maxLength: 160,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'نبذة عنك',
                hintText: 'اكتب شيئاً قصيراً عن نفسك...',
                prefixIcon: Icon(Icons.info_outline),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'البريد الإلكتروني',
                prefixIcon: Icon(Icons.email_outlined),
                border: OutlineInputBorder(),
              ),
              child: Text(widget.user.email ?? 'غير متوفر'),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: saving ? null : saveProfile,
              icon: saving
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_outlined),
              label: const Text('حفظ التغييرات'),
            ),
          ],
        );
      },
    ),
  );
}

class ConversationPage extends StatefulWidget {
  const ConversationPage({super.key, required this.chatId, required this.title});
  final String chatId;
  final String title;
  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  final controller = TextEditingController();
  bool sending = false;
  @override
  void dispose() { controller.dispose(); super.dispose(); }

  Future<void> send() async {
    final value = controller.text.trim();
    if (value.isEmpty || sending) return;
    setState(() => sending = true);
    try {
      await ChatService().sendTextMessage(
        chatId: widget.chatId,
        senderId: FirebaseAuth.instance.currentUser!.uid,
        text: value);
      controller.clear();
    } on FirebaseException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال الرسالة: ' + (e.message ?? e.code))));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: Column(children: [
      Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ChatService().watchMessages(widget.chatId),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('خطأ في تحميل الرسائل: ' + snapshot.error.toString()));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) return const Center(child: Text('ابدأ أول رسالة بينكما'));
          return ListView.builder(
            padding: const EdgeInsets.all(16), itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data();
              final mine = data['senderId'] == FirebaseAuth.instance.currentUser?.uid;
              return Align(
                alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 320),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: mine ? Theme.of(context).colorScheme.primary : Colors.white,
                    borderRadius: BorderRadius.circular(18)),
                  child: Text(data['text'] as String? ?? '',
                    style: TextStyle(color: mine ? Colors.white : Colors.black87)),
                ),
              );
            },
          );
        },
      )),
      SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(children: [
          Expanded(child: TextField(controller: controller, minLines: 1, maxLines: 4,
            onSubmitted: (_) => send(),
            decoration: InputDecoration(hintText: 'اكتب رسالة...', filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none)))),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: sending ? null : send,
            icon: const Icon(Icons.send_rounded)),
        ]),
      )),
    ]),
  );
}
