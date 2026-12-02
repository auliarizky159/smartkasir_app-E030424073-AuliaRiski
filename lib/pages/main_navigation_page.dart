
import 'package:flutter/material.dart';

// Import halaman untuk setiap tab navigasi.
import 'dashboard_page.dart';
import 'transaksi_pos_page.dart';
import 'riwayat_transaksi_page.dart';
import 'profil_toko_page.dart';

// Halaman utama navigasi aplikasi SmartKasir.
class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  // Menyimpan indeks tab yang sedang aktif.
  int _currentIndex = 0;

  // Daftar halaman utama aplikasi SmartKasir.
  final List<Widget> _pages = [
    const DashboardPage(),
    const TransaksiPosPage(),
    const RiwayatTransaksiPage(),
    const ProfilTokoPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Menampilkan halaman sesuai tab yang dipilih.
      body: _pages[_currentIndex],

      // Navigasi utama di bagian bawah aplikasi.
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,

          // Mengubah halaman ketika tab dipilih.
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },

          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF1E3A8A),
          unselectedItemColor: Colors.grey.shade500,

          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),

          unselectedLabelStyle: const TextStyle(
            fontSize: 10,
          ),

          // Daftar tombol navigasi.
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_outlined),
              activeIcon: Icon(Icons.storefront),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart_outlined),
              activeIcon: Icon(Icons.shopping_cart),
              label: 'Kasir',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Riwayat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.store_outlined),
              activeIcon: Icon(Icons.store),
              label: 'Toko',
            ),
          ],
        ),
      ),
    );
  }
}
