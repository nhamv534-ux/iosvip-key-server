
import SwiftUI
import UIKit

// MARK: - Văn Nhâm App

@main
struct VanNhamApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Models

struct GameProfile: Codable, Identifiable {
    var id = UUID()
    var name: String
    var game: String
    var aimHead: Double
    var aimDrag: Double
    var aimBody: Double
    var sensitivity: Double
}

// MARK: - Main View

struct ContentView: View {

    @AppStorage("savedProfiles")
    private var savedProfiles = "[]"

    @State private var game = "FFVN"
    @State private var aimHead = 85.0
    @State private var aimDrag = 90.0
    @State private var aimBody = 75.0
    @State private var sensitivity = 95.0

    @State private var profileName = "My VIP"
    @State private var profiles: [GameProfile] = []

    @State private var selectedTab = 0
    @State private var message = ""
    @State private var showMessage = false

    private let neon = Color(red: 0.55, green: 0.25, blue: 1.0)

    var body: some View {
        ZStack {
            Image("VanNhamBackground")
                .resizable()
                .scaledToFill()
                .overlay(Color.black.opacity(0.18))
                .ignoresSafeArea()

            VStack(spacing: 0) {
                header

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        if selectedTab == 0 {
                            dashboard
                        } else if selectedTab == 1 {
                            sensitivityPage
                        } else {
                            profilePage
                        }
                    }
                    .padding()
                }

                tabBar
            }
        }
        .onAppear {
            loadProfiles()
        }
        .alert("Văn Nhâm", isPresented: $showMessage) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message)
        }
    }

    // MARK: Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("VĂN NHÂM")
                    .font(.system(size: 25, weight: .black))
                    .foregroundStyle(.white)

                Text("PREMIUM CONTROL CENTER")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(3)
                    .foregroundStyle(neon)

                Text("IPHONE • iOS \(UIDevice.current.systemVersion)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.gray)
            }

            Spacer()

            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 25))
                .foregroundStyle(neon)
                .padding(13)
                .background(neon.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 15))
        }
        .padding()
    }

    // MARK: Dashboard

    private var dashboard: some View {
        VStack(spacing: 18) {

            HStack {
                Text("DASHBOARD")
                    .font(.headline)
                    .foregroundStyle(.white)

                Spacer()

                Text("VIP ACCESS")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.green)
            }

            // Game selection

            VStack(alignment: .leading, spacing: 12) {
                sectionTitle("CHỌN PHIÊN BẢN GAME")

                Picker("Game", selection: $game) {
                    Text("FFVN").tag("FFVN")
                    Text("FF MAX").tag("FF MAX")
                    Text("FF THƯỜNG").tag("FF THƯỜNG")
                }
                .pickerStyle(.segmented)
            }
            .panel()

            // Feature cards

            sectionTitle("AIM TRAINING")

            HStack(spacing: 12) {
                featureCard(
                    icon: "scope",
                    title: "AIM CỔ",
                    subtitle: "Head aim practice",
                    color: .purple
                )

                featureCard(
                    icon: "arrow.up.right",
                    title: "AIM DRAG",
                    subtitle: "Drag practice",
                    color: .cyan
                )
            }

            featureCard(
                icon: "target",
                title: "AIM BODY",
                subtitle: "Body tracking practice",
                color: .pink
            )

            // Sensitivity

            VStack(alignment: .leading, spacing: 15) {
                sectionTitle("ĐỘ NHẠY TD CAO")

                sensitivitySlider(
                    title: "Aim cổ",
                    value: $aimHead
                )

                sensitivitySlider(
                    title: "AimDrag",
                    value: $aimDrag
                )

                sensitivitySlider(
                    title: "AimBody",
                    value: $aimBody
                )

                sensitivitySlider(
                    title: "Độ nhạy tổng",
                    value: $sensitivity
                )

                Button {
                    resetSettings()
                } label: {
                    Label("Đặt lại thông số", systemImage: "arrow.counterclockwise")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }
            }
            .panel()

            fpsCard

            Button {
                selectedTab = 2
            } label: {
                Label("QUẢN LÝ PROFILE", systemImage: "folder.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        LinearGradient(
                            colors: [neon, .purple],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 15))
            }
        }
    }

    // MARK: Sensitivity Page

    private var sensitivityPage: some View {
        VStack(alignment: .leading, spacing: 20) {
            sectionTitle("SENSITIVITY SETTINGS")

            Text("Điều chỉnh các giá trị tham khảo để luyện tập và tự thiết lập độ nhạy trong game.")
                .font(.caption)
                .foregroundStyle(.gray)

            VStack(spacing: 20) {
                sensitivitySlider(title: "Aim cổ", value: $aimHead)
                sensitivitySlider(title: "AimDrag", value: $aimDrag)
                sensitivitySlider(title: "AimBody", value: $aimBody)
                sensitivitySlider(title: "Độ nhạy tổng", value: $sensitivity)
            }
            .panel()

            Text("Lưu ý: Các thanh điều chỉnh chỉ lưu thông số tham khảo trong ứng dụng. Chúng không tự thay đổi cài đặt bên trong Free Fire.")
                .font(.caption)
                .foregroundStyle(.orange)
                .padding()
                .background(.orange.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: Profiles

    private var profilePage: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionTitle("MY PROFILES")

            TextField("Tên cấu hình", text: $profileName)
                .padding()
                .background(.white.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            Button {
                saveProfile()
            } label: {
                Label("LƯU CẤU HÌNH", systemImage: "square.and.arrow.down.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(neon)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            sectionTitle("DANH SÁCH ĐÃ LƯU")

            if profiles.isEmpty {
                Text("Chưa có profile nào.")
                    .foregroundStyle(.gray)
                    .padding()
            }

            ForEach(profiles) { profile in
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(profile.name)
                            .font(.headline)

                        Text(profile.game)
                            .font(.caption)
                            .foregroundStyle(.gray)
                    }

                    Spacer()

                    Button("Tải") {
                        loadProfile(profile)
                    }
                    .font(.caption.bold())
                    .foregroundStyle(.cyan)

                    Button {
                        deleteProfile(profile)
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(.red)
                    }
                }
                .padding()
                .background(.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    // MARK: FPS Card

    private var fpsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("DEVICE OPTIMIZATION", systemImage: "speedometer")
                .font(.headline)
                .foregroundStyle(.green)

            optimizationRow("Bật chế độ tập trung", "focus")
            optimizationRow("Tắt ứng dụng nền không cần thiết", "apps.iphone")
            optimizationRow("Giữ thiết bị mát", "thermometer.medium")
            optimizationRow("Đảm bảo pin đủ", "battery.100")

            Text("Văn Nhâm không ép FPS, không mở khóa FPS và không sửa đổi dữ liệu game.")
                .font(.caption2)
                .foregroundStyle(.gray)
        }
        .panel()
    }

    // MARK: Components

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .black))
            .tracking(1.5)
            .foregroundStyle(.white)
    }

    private func featureCard(
        icon: String,
        title: String,
        subtitle: String,
        color: Color
    ) -> some View {
        HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundStyle(color)
                .frame(width: 48, height: 48)
                .background(color.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 13, weight: .black))

                Text(subtitle)
                    .font(.system(size: 9))
                    .foregroundStyle(.gray)
            }

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }

    private func sensitivitySlider(
        title: String,
        value: Binding<Double>
    ) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(title)
                    .font(.caption.bold())

                Spacer()

                Text("\(Int(value.wrappedValue))")
                    .font(.system(.caption, design: .rounded).bold())
                    .foregroundStyle(.cyan)
            }

            Slider(value: value, in: 0...200, step: 1)
                .tint(neon)
        }
    }

    private func optimizationRow(
        _ title: String,
        _ icon: String
    ) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(.green)

            Text(title)
                .font(.caption)

            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        }
    }

    private func panel<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .padding()
            .background(.white.opacity(0.055))
            .clipShape(RoundedRectangle(cornerRadius: 17))
            .overlay {
                RoundedRectangle(cornerRadius: 17)
                    .stroke(.white.opacity(0.08), lineWidth: 1)
            }
    }

    // MARK: Persistence

    private func loadProfiles() {
        guard let data = savedProfiles.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(
                [GameProfile].self,
                from: data
              ) else {
            profiles = []
            return
        }

        profiles = decoded
    }

    private func persistProfiles() {
        guard let data = try? JSONEncoder().encode(profiles),
              let json = String(data: data, encoding: .utf8) else {
            return
        }

        savedProfiles = json
    }

    private func saveProfile() {
        guard !profileName.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty else {
            message = "Vui lòng nhập tên profile."
            showMessage = true
            return
        }

        let profile = GameProfile(
            name: profileName,
            game: game,
            aimHead: aimHead,
            aimDrag: aimDrag,
            aimBody: aimBody,
            sensitivity: sensitivity
        )

        profiles.append(profile)
        persistProfiles()

        message = "Đã lưu cấu hình thành công!"
        showMessage = true
    }

    private func loadProfile(_ profile: GameProfile) {
        game = profile.game
        aimHead = profile.aimHead
        aimDrag = profile.aimDrag
        aimBody = profile.aimBody
        sensitivity = profile.sensitivity

        message = "Đã tải profile: \(profile.name)"
        showMessage = true

        selectedTab = 0
    }

    private func deleteProfile(_ profile: GameProfile) {
        profiles.removeAll { $0.id == profile.id }
        persistProfiles()
    }

    private func resetSettings() {
        aimHead = 85
        aimDrag = 90
        aimBody = 75
        sensitivity = 95
    }

    // MARK: Tab Bar

    private var tabBar: some View {
        HStack {
            tabButton("house.fill", title: "Home", index: 0)
            tabButton("slider.horizontal.3", title: "Settings", index: 1)
            tabButton("folder.fill", title: "Profile", index: 2)
        }
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(Color.black.opacity(0.65))
    }

    private func tabButton(
        _ icon: String,
        title: String,
        index: Int
    ) -> some View {
        Button {
            selectedTab = index
        } label: {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 19))

                Text(title)
                    .font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(
                selectedTab == index ? neon : .gray
            )
            .frame(maxWidth: .infinity)
        }
    }
}

extension View {
    func panel() -> some View {
        self
            .padding()
            .background(.white.opacity(0.055))
            .clipShape(RoundedRectangle(cornerRadius: 17))
            .overlay {
                RoundedRectangle(cornerRadius: 17)
                    .stroke(.white.opacity(0.08), lineWidth: 1)
            }
    }
}
