import SwiftUI

struct ContentView: View {
    @State private var selectedTab: SidebarTab = .home
    
    var body: some View {
        NavigationSplitView {
            VStack(alignment: .leading, spacing: 0) {
                // App Title
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .font(.title2)
                        .foregroundStyle(.blue)
                    Text("LiveDesk")
                        .font(.title3)
                        .fontWeight(.bold)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 20)
                
                // Navigation Links
                List(SidebarTab.allCases, selection: $selectedTab) { tab in
                    Label(tab.rawValue, systemImage: tab.icon)
                        .padding(.vertical, 4)
                        .tag(tab)
                }
                .listStyle(.sidebar)
                .scrollContentBackground(.hidden)
            }
            .background(Color(red: 0.08, green: 0.09, blue: 0.14))
            .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 250)
            .onChange(of: selectedTab) { _, newTab in
                if newTab != .importVideo {
                    PreviewPlayerManager.shared.stop()
                }
            }
        } detail: {
            ZStack {
                Color(red: 0.06, green: 0.07, blue: 0.12)
                    .ignoresSafeArea()
                
                switch selectedTab {
                case .home:
                    HomeView()
                case .library:
                    LibraryView()
                case .importVideo:
                    ImportVideoView()
                case .displays:
                    DisplaysView()
                case .relaxMode:
                    RelaxModeView()
                case .settings:
                    SettingsView()
                }
            }
        }
        .frame(minWidth: 860, minHeight: 540)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
}
