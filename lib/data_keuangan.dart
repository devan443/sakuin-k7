part of 'main.dart';

class BudgetOverrun {
  const BudgetOverrun(this.category, this.limit, this.spent);
  final String category;
  final int limit;
  final int spent;
  int get excess => spent - limit;
}

class SakuinStore extends ChangeNotifier {
  final SharedPreferencesAsync prefs=SharedPreferencesAsync();
  final SakuinApi api = SakuinApi();
  bool loading=true, signedIn=false;
  String displayName='', userEmail='';
  int? currentUserId;
  bool budgetAlerts=true;
  bool darkMode=false;
  String languageCode='id';
  final List<Map<String,dynamic>> workspaces=[];
  final List<Map<String,dynamic>> pendingInvites=[];
  final List<Map<String,dynamic>> members=[];
  final List<Map<String,dynamic>> invites=[];

  String? sessionToken;
  int? activeWorkspaceId;
  String workspaceRole='viewer';
  bool get canEdit => signedIn && (workspaceRole=='owner' || workspaceRole=='editor');
  bool get canManageMembers => signedIn && workspaceRole=='owner';
  bool get isViewer => signedIn && !canEdit;
  String get roleLabel => workspaceRole=='editor'?'Editor':
  workspaceRole=='viewer'?'Viewer':'Owner';
  final List<PocketAccount> accounts=[];
  final List<PocketEntry> entries=[];
  final List<PocketDebt> debts=[];
  final Map<String,int> budgets={};
  final Map<String,int> _categoryIds={};
  bool remoteFinance=false;
  String workspaceName='Keuangan Pribadi';
  static const categories=['Makanan & Minuman','Belanja Bulanan','Hiburan',
    'Biaya Admin','Donasi','Hadiah','Investasi','Kesehatan','Liburan','Pajak',
    'Pembayaran','Pendidikan','Pengeluaran Bisnis','Perlengkapan Rumah Tangga',
    'Tagihan Rutin','Transportasi','Lainnya'];

  Future<void> load() async {
    try {
      final savedFormat=await prefs.getString('sakuin_money_format');
      if(['prefix','spaced','suffix'].contains(savedFormat)) activeMoneyFormat=savedFormat!;
      budgetAlerts=await prefs.getBool('sakuin_budget_alerts')??true;
      darkMode=await prefs.getBool('sakuin_dark_mode')??false;
      languageCode=await prefs.getString('sakuin_language')??'id';
      if(languageCode!='en')languageCode='id';
      AppLanguage.code=languageCode;
      final raw=await prefs.getString('sakuin_k7_data_v2');
      if(raw!=null){
        final j=jsonDecode(raw) as Map<String,dynamic>;
        displayName=(j['displayName']??'') as String;
        userEmail=(j['userEmail']??'') as String;
        workspaceName=(j['workspaceName']??'Keuangan Pribadi') as String;
        accounts.addAll((j['accounts'] as List<dynamic>? ?? []).map((e)=>PocketAccount.fromJson(e as Map<String,dynamic>)));
        entries.addAll((j['entries'] as List<dynamic>? ?? []).map((e)=>PocketEntry.fromJson(e as Map<String,dynamic>)));
        debts.addAll((j['debts'] as List<dynamic>? ?? []).map((e)=>PocketDebt.fromJson(e as Map<String,dynamic>)));
        (j['budgets'] as Map<String,dynamic>? ?? {}).forEach((k,v)=>budgets[k]=(v as num).toInt());
      } else {
        _seedDesignReferences();
      }
    } catch (_) {
      accounts.clear(); entries.clear(); debts.clear(); budgets.clear();
    }
    loading=false;notifyListeners();
  }

  void _seedDesignReferences() {
    accounts.addAll([
      PocketAccount(id:'bca',name:'BCA',opening:850000),
      PocketAccount(id:'bri',name:'BRI',opening:1000000),
      PocketAccount(id:'mandiri',name:'Mandiri',opening:1200000),
      PocketAccount(id:'dana',name:'DANA',opening:400000),
      PocketAccount(id:'gopay',name:'GoPay',opening:300000),
      PocketAccount(id:'ovo',name:'OVO',opening:200000),
      PocketAccount(id:'cash',name:'Tunai',opening:450000),
    ]);
    final now=DateTime.now();
    DateTime days(int n)=>DateTime(now.year,now.month,now.day-n);
    entries.addAll([
      PocketEntry(id:'sample1',title:'Belanja mingguan',category:'Belanja Bulanan',
          accountId:'bca',amount:350000,kind:'expense',time:days(2)),
      PocketEntry(id:'sample2',title:'Bensin motor',category:'Transportasi',
          accountId:'cash',amount:50000,kind:'expense',time:days(3)),
      PocketEntry(id:'sample3',title:'Proyek desain',category:'Pemasukan',
          accountId:'bca',amount:2000000,kind:'income',time:days(5)),
    ]);
    budgets.addAll({'Makanan & Minuman':3000000,'Belanja Bulanan':1500000,
      'Hiburan':2500000,'Tagihan Rutin':1500000,'Transportasi':1500000});

    debts.addAll([
      PocketDebt(id:'debt1',name:'Budi Santoso',total:1500000,remaining:1000000,
          isDebt:true,accountId:'bca',date:days(12),note:'Pinjaman kebutuhan rumah'),
      PocketDebt(id:'debt2',name:'Sari Wijaya',total:750000,remaining:750000,
          isDebt:true,accountId:'bca',date:days(10),note:'Biaya servis motor'),
      PocketDebt(id:'debt3',name:'Rina Putri',total:1000000,remaining:750000,
          isDebt:false,accountId:'bca',date:days(15),note:'Pinjaman biaya kuliah'),
      PocketDebt(id:'debt4',name:'Fajar Nugraha',total:500000,remaining:500000,
          isDebt:false,accountId:'bca',date:days(13),note:'Talangan perjalanan'),
    ]);
  }

  Future<void> save() async {
    final data={'displayName':displayName,'userEmail':userEmail,
      'workspaceName':workspaceName,
      'accounts':accounts.map((a)=>a.toJson()).toList(),
      'entries':entries.map((e)=>e.toJson()).toList(),
      'debts':debts.map((d)=>d.toJson()).toList(),
      'budgets':budgets};
    await prefs.setString('sakuin_k7_data_v2',jsonEncode(data));
  }
  void changed() {
    notifyListeners();
    if (!remoteFinance) save();
  }
  String get accountInitials=>initials(displayName.isEmpty?'SAKUIN':displayName);

  Future<void> setDarkMode(bool selected) async {
    darkMode=selected;
    await prefs.setBool('sakuin_dark_mode',selected);
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    if(code!='id' && code!='en')return;
    languageCode=code;
    AppLanguage.code=code;
    await prefs.setString('sakuin_language',code);
    notifyListeners();
  }

  Future<void> setMoneyFormat(String format) async {
    if(!['prefix','spaced','suffix'].contains(format)) return;
    activeMoneyFormat=format;
    await prefs.setString('sakuin_money_format',format);
    notifyListeners();
  }
  Future<void> setBudgetAlerts(bool enabled) async {
    budgetAlerts=enabled;
    await prefs.setBool('sakuin_budget_alerts',enabled);
    notifyListeners();
  }
  Future<void> updateProfile(String name) async {
    final token=sessionToken;
    if(token==null)throw const SakuinApiException('Silakan login kembali.');
    final result=await api.request('update_profile',{'name':name.trim()},token:token);
    final user=Map<String,dynamic>.from(result['user'] as Map);
    displayName='${user['name']}';
    userEmail='${user['email']}';
    notifyListeners();
  }
  Future<void> changePassword(String oldPassword,String newPassword) async {
    final token=sessionToken;
    if(token==null)throw const SakuinApiException('Silakan login kembali.');
    await api.request('change_password',{
      'old_password':oldPassword,'new_password':newPassword},token:token);
  }
  Future<void> refreshWorkspaces() async {
    final token=sessionToken;
    if(token==null)throw const SakuinApiException('Silakan login kembali.');
    final result=await api.request('workspaces',{},token:token);
    workspaces..clear()..addAll((result['workspaces'] as List)
        .map((e)=>Map<String,dynamic>.from(e as Map)));
    pendingInvites..clear()..addAll((result['pending'] as List)
        .map((e)=>Map<String,dynamic>.from(e as Map)));
    final selected=workspaces.where((w)=>integerOf(w['id'])==activeWorkspaceId).firstOrNull;
    if(selected!=null) {
      workspaceName='${selected['name']}';workspaceRole='${selected['role']}';
    }
    notifyListeners();
  }
  Future<void> switchWorkspace(Map<String,dynamic> ws) async {
    final previousId=activeWorkspaceId,previousRole=workspaceRole,previousName=workspaceName;
    activeWorkspaceId=integerOf(ws['id']);
    workspaceRole='${ws['role']}';workspaceName='${ws['name']}';
    try { await refreshFinance(); }
    catch(_) {activeWorkspaceId=previousId;workspaceRole=previousRole;
    workspaceName=previousName;rethrow;}
    notifyListeners();
  }
  Future<void> createWorkspace(String name) async {
    final token=sessionToken;
    if(token==null)throw const SakuinApiException('Silakan login kembali.');
    final result=await api.request('create_workspace',{'name':name.trim()},token:token);
    await refreshWorkspaces();
    final id=integerOf(result['workspace_id']);
    final created=workspaces.where((w)=>integerOf(w['id'])==id).firstOrNull;
    if(created!=null) await switchWorkspace(created);
  }
  Future<Map<String,dynamic>> inviteMember(String email,String role) async {
    if(!canManageMembers) throw const SakuinApiException('Hanya Owner yang bisa mengundang anggota.');
    final response = await financeRequest('invite',{'email':email.trim().toLowerCase(),'role':role});
    await refreshFinance();
    return response;
  }
  Future<void> changeMemberRole(int id,String role) async {
    if(!canManageMembers) throw const SakuinApiException('Hanya Owner yang bisa mengubah role anggota.');
    await financeRequest('update_member',{'user_id':id,'role':role});
    await refreshFinance();
  }
  Future<void> answerInvite(int id,bool accept) async {
    final token=sessionToken;
    if(token==null)throw const SakuinApiException('Silakan login kembali.');
    await api.request('answer_invite',{'invite_id':id,'accept':accept},token:token);
    await refreshWorkspaces();
  }

  Future<void> register(String name,String email,String password) =>
      _authenticate('register', name:name, email:email, password:password);
  Future<void> login(String email,String password) =>
      _authenticate('login', email:email, password:password);

  Future<void> _authenticate(String action, {String? name,
    required String email, required String password}) async {
    final payload=<String,dynamic>{
      'email': email.trim().toLowerCase(),
      'password': password,
      if(name!=null) 'name': name.trim(),
    };
    final response=await api.request(action, payload);
    final token=response['token'];
    final user=response['user'];
    if(token is! String || token.length!=64 || user is! Map) {
      throw const SakuinApiException('Respons login server tidak lengkap.');
    }
    final workspaceResponse=await api.request('workspaces', {}, token:token);
    final list=workspaceResponse['workspaces'];
    if(list is! List || list.isEmpty || list.first is! Map) {
      throw const SakuinApiException('Akun belum mempunyai workspace yang dapat diakses.');
    }
    final ws=Map<String,dynamic>.from(list.first as Map);
    final workspaceId=integerOf(ws['id']);
    if(workspaceId<=0) throw const SakuinApiException('ID workspace dari server tidak valid.');
    final remoteUser=Map<String,dynamic>.from(user);
    currentUserId=integerOf(remoteUser['id']);
    workspaces..clear()..addAll(list.map((e)=>Map<String,dynamic>.from(e as Map)));
    pendingInvites..clear()..addAll((workspaceResponse['pending'] as List? ?? [])
        .map((e)=>Map<String,dynamic>.from(e as Map)));
    sessionToken=token;
    activeWorkspaceId=workspaceId;
    workspaceRole='${ws['role']??'viewer'}';
    workspaceName='${ws['name']??'Keuangan Pribadi'}';
    displayName='${remoteUser['name']??''}';
    userEmail='${remoteUser['email']??''}';
    try {
      await refreshFinance();
    } catch (_) {
      sessionToken=null;
      activeWorkspaceId=null;
      rethrow;
    }
    signedIn=true;
    notifyListeners();
  }

  Future<Map<String,dynamic>> financeRequest(String action,
      [Map<String,dynamic> params=const {}]) async {
    final token=sessionToken;
    final ws=activeWorkspaceId;
    if(token==null || ws==null) {
      throw const SakuinApiException('Sesi belum siap. Silakan masuk lagi.');
    }
    return api.request(action, <String,dynamic>{'workspace_id':ws, ...params}, token:token);
  }

  int? _categoryId(String kind,String category) {
    final effective=kind=='income' ? 'Pemasukan Lain' : category;
    return _categoryIds['$kind|$effective'];
  }

  Future<void> refreshFinance() async {
    final json=await financeRequest('dashboard');
    final rawAccounts=json['accounts'];
    final rawTransactions=json['transactions'];
    final rawTransfers=json['transfers'];
    final rawCategories=json['categories'];
    if(rawAccounts is! List || rawTransactions is! List ||
        rawTransfers is! List || rawCategories is! List) {
      throw const SakuinApiException('Respons dashboard belum lengkap.');
    }
    final freshAccounts=<PocketAccount>[];
    for(final a in rawAccounts) {
      final m=Map<String,dynamic>.from(a as Map);
      freshAccounts.add(PocketAccount(
          id:'${m['id']}', name:'${m['name']}',
          opening:integerOf(m['opening_balance']), serverBalance:integerOf(m['balance'])));
    }
    final freshCategoryIds=<String,int>{};
    for(final category in rawCategories) {
      final m=Map<String,dynamic>.from(category as Map);
      freshCategoryIds['${m['kind']}|${m['name']}']=integerOf(m['id']);
    }
    final freshEntries=<PocketEntry>[];
    for(final t in rawTransactions) {
      final m=Map<String,dynamic>.from(t as Map);
      final kind='${m['kind']}';
      final fullDescription='${m['description']}';
      final separatorPos=fullDescription.indexOf(entryNoteSeparator);
      final title=separatorPos<0 ? fullDescription : fullDescription.substring(0,separatorPos);
      final note=separatorPos<0 ? '' : fullDescription.substring(separatorPos+entryNoteSeparator.length);
      freshEntries.add(PocketEntry(
        id:'${m['id']}', title:title,note:note,
        category:kind=='income' ? 'Pemasukan' : '${m['category_name']??'Lainnya'}',
        accountId:'${m['account_id']}',
        amount:integerOf(m['amount']), kind:kind,
        time:DateTime.parse('${m['date']}'), hasReceipt:integerOf(m['has_receipt'])==1,
      ));
    }
    for(final t in rawTransfers) {
      final m=Map<String,dynamic>.from(t as Map);
      freshEntries.add(PocketEntry(
          id:'transfer-${m['id']}', title:'Pindah saldo',category:'Pindah Saldo',
          accountId:'${m['from_account_id']}', destinationId:'${m['to_account_id']}',
          amount:integerOf(m['amount']),kind:'transfer',
          time:DateTime.parse('${m['date']}')));
    }
    freshEntries.sort((a,b)=>b.time.compareTo(a.time));

    final freshDebts=<PocketDebt>[];
    final rawDebts=json['debts'];
    if(rawDebts is List) {
      for(final item in rawDebts) {
        final m=Map<String,dynamic>.from(item as Map);
        freshDebts.add(PocketDebt(id:'${m['id']}',name:'${m['party']}',
            total:integerOf(m['amount']),remaining:integerOf(m['remaining']),
            isDebt:m['type']=='debt',accountId:'${m['account_id']}',
            date:DateTime.parse('${m['date']}'),
            dueDate:m['due_date']==null?null:DateTime.tryParse('${m['due_date']}'),
            note:'${m['note']??''}'));
      }
    }
    final freshBudgets=<String,int>{};
    final rawBudgets=json['budgets'];
    final currentPeriod='${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2,'0')}';
    if(rawBudgets is List) {
      for(final item in rawBudgets) {
        final m=Map<String,dynamic>.from(item as Map);
        if('${m['period']}'==currentPeriod) {
          freshBudgets['${m['category_name']}']=integerOf(m['amount']);
        }
      }
    }
    accounts..clear()..addAll(freshAccounts);
    entries..clear()..addAll(freshEntries);
    debts..clear()..addAll(freshDebts);
    budgets..clear()..addAll(freshBudgets);
    members..clear()..addAll((json['members'] as List? ?? [])
        .map((e)=>Map<String,dynamic>.from(e as Map)));
    invites..clear()..addAll((json['invites'] as List? ?? [])
        .map((e)=>Map<String,dynamic>.from(e as Map)));
    _categoryIds..clear()..addAll(freshCategoryIds);
    remoteFinance=true;
    notifyListeners();
  }

  void logout(){
    sessionToken=null;
    activeWorkspaceId=null;
    currentUserId=null;
    workspaces.clear();pendingInvites.clear();members.clear();invites.clear();
    signedIn=false;
    remoteFinance=false;
    workspaceRole='viewer';
    accounts.clear(); entries.clear(); debts.clear(); budgets.clear(); _categoryIds.clear();
    notifyListeners();
  }
  String accountName(String id){
    for(final a in accounts){if(a.id==id)return a.name;}
    return 'Rekening';
  }
  int balance(String id){
    final a=accounts.where((a)=>a.id==id).firstOrNull;
    if(a==null) return 0;
    if(remoteFinance) return a.serverBalance??0;
    var sum=a.opening;
    for(final e in entries){
      if(e.accountId==id){
        if(e.kind=='income' || e.kind=='adjustment')sum+=e.amount;
        if(e.kind=='expense' || e.kind=='transfer')sum-=e.amount;
      }
      if(e.kind=='transfer' && e.destinationId==id)sum+=e.amount;
    }
    return sum;
  }
  int get totalBalance=>accounts.fold(0,(s,a)=>s+balance(a.id));
  int get totalIncome=>entries.where((e)=>e.kind=='income').fold(0,(s,e)=>s+e.amount);
  int get totalExpense=>entries.where((e)=>e.kind=='expense').fold(0,(s,e)=>s+e.amount);
  int incomeFor(DateTime month)=>entries.where((e)=>e.kind=='income' && e.time.year==month.year && e.time.month==month.month).fold(0,(s,e)=>s+e.amount);
  int expenseFor(DateTime month)=>entries.where((e)=>e.kind=='expense' && e.time.year==month.year && e.time.month==month.month).fold(0,(s,e)=>s+e.amount);
  int spent(String category,DateTime month)=>entries.where((e)=>e.kind=='expense' && e.category==category && e.time.year==month.year && e.time.month==month.month).fold(0,(s,e)=>s+e.amount);
  int debtSum(bool isDebt)=>debts.where((d)=>d.isDebt==isDebt).fold(0,(s,d)=>s+d.remaining);

  int get totalBudgetLimit => budgets.values.where((v)=>v>0).fold(0,(s,v)=>s+v);
  int budgetedSpend(DateTime month) => budgets.entries.where((e)=>e.value>0)
      .fold(0,(sum,e)=>sum+spent(e.key,month));
  int budgetRemaining(DateTime month) => totalBudgetLimit-budgetedSpend(month);
  List<BudgetOverrun> exceededBudgets(DateTime month) {
    final result=<BudgetOverrun>[];
    for(final b in budgets.entries) {
      if(b.value<=0)continue;
      final used=spent(b.key,month);
      if(used>b.value)result.add(BudgetOverrun(b.key,b.value,used));
    }
    result.sort((a,b)=>b.excess.compareTo(a.excess));
    return result;
  }

  void _ensureEditor() {
    if(!canEdit) throw const SakuinApiException('Akun Viewer hanya dapat melihat data.');
  }
  Future<bool> addEntry(PocketEntry e,{String? editingId}) async {
    if(e.amount<=0)return false;
    _ensureEditor();
    if(e.kind=='transfer' || e.kind=='adjustment')return false;
    final categoryId=_categoryId(e.kind,e.category);
    if(categoryId==null) throw SakuinApiException('Kategori ${e.category} tidak tersedia di MariaDB.');
    final description=encodeDescription(e);
    if(description.runes.length>240) {
      throw const SakuinApiException('Deskripsi dan catatan terlalu panjang (maksimal 240 karakter total).');
    }
    await financeRequest('save_transaction',{
      if(editingId!=null) 'id':integerOf(editingId),
      'kind':e.kind, 'account_id':integerOf(e.accountId),
      'category_id':categoryId,'amount':e.amount,
      'date':sqlDate(e.time), 'description':description,
    });
    await refreshFinance();
    return true;
  }
  Future<ScanSaveResult> saveScannedEntry(PocketEntry entry, Uint8List image, String ocrText) async {
    _ensureEditor();
    final categoryId=_categoryId('expense',entry.category);
    if(categoryId==null)throw const SakuinApiException('Kategori belum tersedia di MariaDB.');
    final response=await financeRequest('save_transaction',{
      'kind':'expense','account_id':integerOf(entry.accountId),
      'category_id':categoryId,'amount':entry.amount,'date':sqlDate(entry.time),
      'description':encodeDescription(entry),
    });
    final transactionId=integerOf(response['transaction_id']);
    if(transactionId<=0) {
      try {await refreshFinance();} catch (_) {/* ID belum ada; hindari kirim ulang. */}
      return const ScanSaveResult(transactionId:0,receiptSaved:false,
          uploadError:'Transaksi sudah masuk MariaDB, tetapi API tidak mengirim ID. '
              'Jangan simpan lagi karena bisa membuat duplikat. '
              'Perbaiki bagian save_transaction pada api.php, lalu periksa riwayat.');
    }
    // Jangan jadikan kegagalan refresh sebagai kegagalan simpan: ID sudah ada.
    try {await refreshFinance();} catch (_) {/* Dapat diperbarui kembali dari dashboard. */}
    try {
      await retryReceiptUpload(transactionId,image,ocrText);
      return ScanSaveResult(transactionId:transactionId,receiptSaved:true);
    } catch (error) {
      try {await refreshFinance();} catch (_) {/* Pertahankan error upload awal. */}
      return ScanSaveResult(transactionId:transactionId,receiptSaved:false,uploadError:'$error');
    }
  }

  Future<void> retryReceiptUpload(int transactionId, Uint8List image, String ocrText) async {
    _ensureEditor();
    if(image.lengthInBytes>4*1024*1024)throw const SakuinApiException('Foto maksimal 4 MB. Pilih atau kompres foto lain.');
    final token=sessionToken;
    final ws=activeWorkspaceId;
    if(token==null || ws==null) throw const SakuinApiException('Silakan login kembali.');
    try {
      await api.request('upload_receipt',{
        'workspace_id':ws,
        'transaction_id':transactionId,
        'image_base64':base64Encode(image),
        'ocr_text':ocrText,
      },token:token,timeout:const Duration(seconds:65));
    } catch(e) {
      // Respons upload bisa terputus setelah Cloudinary/DB berhasil.
      // Jika server sudah mencatat struk, perlakukan sebagai sukses.
      try {
        await refreshFinance();
        if(entries.any((item)=>item.id=='$transactionId' && item.hasReceipt))return;
      } catch(_) { /* Pertahankan pesan kesalahan upload awal. */ }
      rethrow;
    }
    // Upload telah dikonfirmasi server. Kegagalan refresh dashboard tidak
    // berarti foto gagal diunggah, jadi jangan menyuruh pengguna upload ulang.
    try {await refreshFinance();} catch (_) {/* Muat ulang ketika kembali ke dashboard. */}
  }

  Future<Uint8List> receiptImage(String id) async {
    final token=sessionToken;
    final ws=activeWorkspaceId;
    if(token==null || ws==null)throw const SakuinApiException('Silakan login kembali.');
    final response=await api.request('receipt_view',{'workspace_id':ws,'transaction_id':integerOf(id)},token:token,timeout:const Duration(seconds:45));
    return base64Decode('${response['image_base64']}');
  }

  Future<void> deleteEntry(String id) async {
    _ensureEditor();
    await financeRequest('delete_transaction', {'id':integerOf(id)});
    await refreshFinance();
  }
  Future<void> addAccount(String name,int opening) async {
    _ensureEditor();
    await financeRequest('save_account',{'name':name,'opening_balance':opening});
    await refreshFinance();
  }
  Future<void> editAccount(PocketAccount acc,String name,int opening) async {
    _ensureEditor();
    await financeRequest('save_account',{'id':integerOf(acc.id),'name':name,'opening_balance':opening});
    await refreshFinance();
  }
  Future<bool> transfer(String from,String to,int amount,int fee) async {
    if(amount<=0 || from==to || balance(from)<amount+fee)return false;
    _ensureEditor();
    await financeRequest('transfer',{
      'from_account_id':integerOf(from),'to_account_id':integerOf(to),
      'amount':amount,'fee':fee,'date':sqlDate(DateTime.now()),
    });
    await refreshFinance();
    return true;
  }
  Future<void> setBudget(String category,int amount) async {
    _ensureEditor();
    final id=_categoryId('expense',category);
    if(id==null)throw const SakuinApiException('Kategori anggaran tidak ditemukan di server.');
    final now=DateTime.now();
    await financeRequest('set_budget',{'category_id':id,'amount':amount,
      'period':'${now.year}-${now.month.toString().padLeft(2,'0')}'});
    await refreshFinance();
  }
  Future<void> addDebt(PocketDebt debt) async {
    _ensureEditor();
    await financeRequest('create_debt',{
      'account_id':integerOf(debt.accountId),'type':debt.isDebt?'debt':'receivable',
      'amount':debt.total,'party':debt.name,'date':sqlDate(debt.date),
      'due_date':debt.dueDate==null?'':sqlDate(debt.dueDate!),
      'note':debt.note,
    });
    await refreshFinance();
  }
  Future<bool> payDebt(PocketDebt debt,int amount,String accountId) async {
    if(amount<=0 || amount>debt.remaining)return false;
    if(debt.isDebt && balance(accountId)<amount)return false;
    _ensureEditor();
    await financeRequest('pay_debt',{'debt_id':integerOf(debt.id),
      'account_id':integerOf(accountId),'amount':amount,'date':sqlDate(DateTime.now())});
    await refreshFinance();
    return true;
  }

}