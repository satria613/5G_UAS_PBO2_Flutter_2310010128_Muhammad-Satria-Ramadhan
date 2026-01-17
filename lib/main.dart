import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';

// ==========================================
// 1. MODEL DATA
// ==========================================
class DataBencana {
  int id;
  String title;
  String keterangan;
  int jumlahKorban;

  DataBencana({
    required this.id,
    required this.title,
    required this.keterangan,
    required this.jumlahKorban,
  });

  factory DataBencana.fromJson(Map<String, dynamic> json) {
    return DataBencana(
      id: json['id'],
      title: json['title'] ?? '',
      keterangan: json['keterangan'] ?? '',
      jumlahKorban: int.tryParse(json['jumlah_korban'].toString()) ?? 0,
    );
  }
}

// ==========================================
// 2. API SERVICE
// ==========================================
class ApiService {
  // Gunakan localhost untuk Chrome/Windows
  // Jika pakai HP Android (Fisik), ganti dengan IP Laptop (misal: 192.168.1.5)
  static const String baseUrl = 'http://localhost:8000/api/data-bencana';

  Future<List<DataBencana>> fetchData() async {
    final response = await http.get(Uri.parse(baseUrl));
    if (response.statusCode == 200) {
      List<dynamic> data = json.decode(response.body);
      return data.map((json) => DataBencana.fromJson(json)).toList();
    } else {
      throw Exception('Gagal load data');
    }
  }

  Future<bool> createData(String title, String ket, int korban) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'title': title, 'keterangan': ket, 'jumlah_korban': korban}),
    );
    return response.statusCode == 201;
  }

  Future<bool> updateData(int id, String title, String ket, int korban) async {
    final response = await http.put(
      Uri.parse('$baseUrl/$id'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'title': title, 'keterangan': ket, 'jumlah_korban': korban}),
    );
    return response.statusCode == 200;
  }

  Future<bool> deleteData(int id) async {
    final response = await http.delete(Uri.parse('$baseUrl/$id'));
    return response.statusCode == 200;
  }
}

// ==========================================
// 3. MAIN UI (DESAIN BARU)
// ==========================================
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Command Center',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF050505),
        textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFF3B3B), // Neon Red
          secondary: Color(0xFFFF9E3B), // Neon Orange
        ),
      ),
      home: const DashboardPage(),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final ApiService _apiService = ApiService();
  List<DataBencana> _dataList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  Future<void> _refreshData() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.fetchData();
      setState(() {
        _dataList = data;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Hitung total korban untuk Dashboard
  int get _totalKorban => _dataList.fold(0, (sum, item) => sum + item.jumlahKorban);
  int get _totalKejadian => _dataList.length;

  void _showFormDialog({DataBencana? data}) {
    final isEdit = data != null;
    final titleCtrl = TextEditingController(text: data?.title ?? '');
    final ketCtrl = TextEditingController(text: data?.keterangan ?? '');
    final korbanCtrl = TextEditingController(text: data?.jumlahKorban.toString() ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFFF3B3B), width: 1)),
        title: Text(
          isEdit ? 'UPDATE INTEL' : 'LAPOR INSIDEN',
          style: GoogleFonts.teko(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTextField(titleCtrl, 'Jenis Bencana', Icons.warning_amber),
            const SizedBox(height: 10),
            _buildTextField(ketCtrl, 'Lokasi / Detail', Icons.map),
            const SizedBox(height: 10),
            _buildTextField(korbanCtrl, 'Jumlah Korban', Icons.person_off, isNumber: true),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('BATAL', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF3B3B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final title = titleCtrl.text;
              final ket = ketCtrl.text;
              final korban = int.tryParse(korbanCtrl.text) ?? 0;
              
              if (title.isNotEmpty) {
                Navigator.pop(ctx); // Tutup dialog
                bool success;
                
                // LOGIKA UPDATE YG AMAN
                if (isEdit) {
                   success = await _apiService.updateData(data.id, title, ket, korban);
                } else {
                   success = await _apiService.createData(title, ket, korban);
                }

                if (success) _refreshData();
              }
            },
            child: Text(isEdit ? 'PERBARUI DATA' : 'KIRIM DATA'),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, IconData icon, {bool isNumber = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFFFF3B3B)),
        filled: true,
        fillColor: Colors.black54,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFFF3B3B))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient Hitam-Merah Gelap
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topLeft,
                radius: 1.5,
                colors: [Color(0xFF2A0000), Color(0xFF000000)],
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER DASHBOARD
                FadeInDown(
                  duration: const Duration(milliseconds: 800),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("COMMAND CENTER",
                            style: GoogleFonts.teko(
                                fontSize: 18, color: Colors.grey, letterSpacing: 4)),
                        Text("MONITOR BENCANA",
                            style: GoogleFonts.teko(
                                fontSize: 36, fontWeight: FontWeight.bold, color: Colors.white)),
                      ],
                    ),
                  ),
                ),

                // KARTU STATISTIK (DASHBOARD)
                FadeInDown(
                  delay: const Duration(milliseconds: 200),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        _buildStatCard("TOTAL KEJADIAN", "$_totalKejadian", Icons.analytics, Colors.blueAccent),
                        const SizedBox(width: 15),
                        _buildStatCard("TOTAL KORBAN", "$_totalKorban", Icons.warning, const Color(0xFFFF3B3B)),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // LIST DATA
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF3B3B)))
                      : _dataList.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.radar, size: 80, color: Colors.white.withValues(alpha: 0.1)),
                                  const SizedBox(height: 10),
                                  const Text("SISTEM AMAN / TIDAK ADA DATA", style: TextStyle(color: Colors.grey)),
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                              itemCount: _dataList.length,
                              itemBuilder: (context, index) {
                                final item = _dataList[index];
                                return FadeInUp(
                                  duration: const Duration(milliseconds: 500),
                                  delay: Duration(milliseconds: index * 100), // Efek muncul bertahap
                                  child: _buildBencanaCard(item),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFFF3B3B),
        onPressed: () => _showFormDialog(),
        icon: const Icon(Icons.add_moderator, color: Colors.white),
        label: Text("LAPOR DARURAT", style: GoogleFonts.teko(fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    );
  }

  // WIDGET KARTU STATISTIK KECIL DI ATAS
  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 10),
            Text(value, style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
            Text(label, style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  // WIDGET KARTU LIST BENCANA
  Widget _buildBencanaCard(DataBencana item) {
    bool isSevere = item.jumlahKorban > 10; 
    
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        // Gradient Glass effect
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1F1F1F), 
            isSevere ? const Color(0xFF3B0000) : const Color(0xFF1A1A2E)
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSevere ? const Color(0xFFFF3B3B).withValues(alpha: 0.5) : Colors.white.withValues(alpha: 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 10,
            offset: const Offset(0, 5),
          )
        ]
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black26,
            shape: BoxShape.circle,
            border: Border.all(color: isSevere ? const Color(0xFFFF3B3B) : Colors.blueAccent),
          ),
          child: Icon(
            isSevere ? Icons.warning : Icons.info, 
            color: isSevere ? const Color(0xFFFF3B3B) : Colors.blueAccent
          ),
        ),
        title: Text(
          item.title,
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(item.keterangan, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSevere ? Colors.red.withValues(alpha: 0.2) : Colors.blue.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${item.jumlahKorban} Jiwa Terdampak',
                style: TextStyle(
                  fontSize: 11, 
                  color: isSevere ? const Color(0xFFFF8080) : Colors.lightBlueAccent,
                  fontWeight: FontWeight.bold
                ),
              ),
            )
          ],
        ),
        trailing: PopupMenuButton(
          icon: const Icon(Icons.more_vert, color: Colors.grey),
          color: const Color(0xFF2C2C2C),
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'edit',
              child: const Row(children: [Icon(Icons.edit, color: Colors.orange, size: 20), SizedBox(width: 10), Text('Edit', style: TextStyle(color: Colors.white))]),
            ),
            PopupMenuItem(
              value: 'delete',
              child: const Row(children: [Icon(Icons.delete, color: Colors.red, size: 20), SizedBox(width: 10), Text('Hapus', style: TextStyle(color: Colors.white))]),
            ),
          ],
          onSelected: (value) async {
            if (value == 'edit') {
              _showFormDialog(data: item);
            } else if (value == 'delete') {
               // Hapus data
               await _apiService.deleteData(item.id);
               _refreshData();
               
               // --- PERBAIKAN UTAMA DI SINI ---
               // Cek apakah layar masih ada (mounted) sebelum menampilkan SnackBar
               if (!mounted) return;
               
               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Data dihapus")));
            }
          },
        ),
      ),
    );
  }
}