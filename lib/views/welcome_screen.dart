import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../config/app_theme.dart';

/// Welcome Screen - Introduces COCOSCRUB and the team
/// Shows onboarding slides and team members
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  late final List<OnboardingData> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      OnboardingData(
        icon: Icons.inventory_2,
        title: 'Smart Inventory Management',
        description:
            'Track your cocoscrub products with real-time inventory updates and low-stock alerts.',
        color: AppTheme.cocoscrubButtonGreen,
      ),
      OnboardingData(
        icon: Icons.shopping_cart,
        title: 'Online Marketplace',
        description:
            'Reach more customers by selling your cocoscrub products directly through our digital platform.',
        color: AppTheme.cocoscrubButtonGreen,
      ),
      OnboardingData(
        icon: Icons.analytics,
        title: 'Sales Analytics',
        description:
            'Make informed decisions with detailed sales reports and performance insights.',
        color: AppTheme.cocoscrubButtonGreen,
      ),
      OnboardingData(
        icon: Icons.people,
        title: 'Meet the Team',
        description:
            'Developed by passionate students to empower local artisans and cooperatives.',
        color: AppTheme.cocoscrubButtonGreen,
        isTeamPage: true,
      ),
    ];
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool showWebWarning = kIsWeb && Uri.base.port != 8080;
    return Scaffold(
      backgroundColor: AppTheme.cocoscrubCream,
      body: SafeArea(
        child: Column(
          children: [
            if (showWebWarning)
              Container(
                width: double.infinity,
                color: Colors.amber[700],
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: const [
                    Icon(Icons.warning, color: Colors.black87),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Web persistence may be lost when Flutter launches Chrome with a temporary profile or random port. Use the "Run Chrome Persistent" task or run_chrome_persistent.bat to keep data across runs.',
                        style: TextStyle(color: Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
            // Skip Button
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, '/login'),
                child: const Text(
                  'Skip',
                  style: TextStyle(
                    color: AppTheme.cocoscrubTextBrown,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            // Page View
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  return _pages[index].isTeamPage
                      ? _buildTeamPage(_pages[index])
                      : _buildOnboardingPage(_pages[index]);
                },
              ),
            ),

            // Page Indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (index) => _buildPageIndicator(index),
              ),
            ),

            const SizedBox(height: 20),

            // Action Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.cocoscrubButtonGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    if (_currentPage == _pages.length - 1) {
                      Navigator.pushReplacementNamed(context, '/login');
                    } else {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                  child: Text(
                    _currentPage == _pages.length - 1 ? 'Get Started' : 'Next',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnboardingPage(OnboardingData data) {
    return Padding(
      padding: const EdgeInsets.all(40.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(data.icon, size: 70, color: data.color),
          ),

          const SizedBox(height: 50),

          // Title
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: AppTheme.cocoscrubTextBrown,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 20),

          // Description
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppTheme.cocoscrubTextBrown,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamPage(OnboardingData data) {
    final teamMembers = [
      TeamMember(
        name: 'Romulo Y. Magos',
        role: 'Project Lead & Backend Developer',
      ),
      TeamMember(
        name: 'Jose Niño A. Agbas',
        role: 'Frontend Developer & UI/UX Designer',
      ),
      TeamMember(name: 'Jandrie P. Daro', role: 'Database Administrator'),
      TeamMember(
        name: 'Stephanie Y. Fernandez',
        role: 'Quality Assurance & Testing',
      ),
      TeamMember(name: 'Janus Y. Daquio', role: 'Quality Assurance & Testing'),
    ];

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Team Icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(data.icon, size: 50, color: data.color),
          ),

          const SizedBox(height: 30),

          // Title
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: AppTheme.cocoscrubTextBrown,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          // Description
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.cocoscrubTextBrown,
            ),
          ),

          const SizedBox(height: 30),

          // Team Members List
          Expanded(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: teamMembers.length,
              itemBuilder: (context, index) {
                return _buildTeamMemberCard(teamMembers[index]);
              },
            ),
          ),

          const SizedBox(height: 20),

          // University/Institution
          const Text(
            '© 2025 COCOSCRUB Ecostore',
            style: TextStyle(fontSize: 12, color: AppTheme.textLight),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamMemberCard(TeamMember member) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.cocoscrubButtonGreen.withValues(alpha: 0.1),
          child: Text(
            member.name[0],
            style: const TextStyle(
              color: AppTheme.cocoscrubButtonGreen,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          member.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: AppTheme.cocoscrubTextBrown,
          ),
        ),
        subtitle: Text(
          member.role,
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
      ),
    );
  }

  Widget _buildPageIndicator(int index) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 8,
      width: _currentPage == index ? 24 : 8,
      decoration: BoxDecoration(
        color: _currentPage == index
            ? AppTheme.cocoscrubButtonGreen
            : AppTheme.cocoscrubButtonGreen.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class OnboardingData {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final bool isTeamPage;

  OnboardingData({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    this.isTeamPage = false,
  });
}

class TeamMember {
  final String name;
  final String role;

  TeamMember({required this.name, required this.role});
}
