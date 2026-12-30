#if os(iOS)
import Foundation
import HealthKit

// Writes finished workouts to Apple Health. It never reads from it.
extension GymLog {
    static let health = HKHealthStore()
    var healthAllowed: Bool {
        HKHealthStore.isHealthDataAvailable()
            && Self.health.authorizationStatus(for:.workoutType()) == .sharingAuthorized
    }
    // iOS shows its permission sheet only once. After a refusal this goes straight to the message in Settings.
    func setHealth(_ on: Bool) {
        healthDenied = false
        guard on else { book.health = false; return }
        Task { @MainActor in
            if HKHealthStore.isHealthDataAvailable() {
                try? await Self.health.requestAuthorization(toShare:[.workoutType()],read:[])
            }
            if healthAllowed {
                book.health = true
                syncHealth()
            } else { healthDenied = true }
        }
    }
    // Sends what is waiting, one item at a time. A failed item stays queued for the next time the app opens.
    func syncHealth() {
        guard !healthBusy, healthAllowed else { return }
        healthBusy = true
        Task { @MainActor in
            defer { healthBusy = false }
            var tried = Set<String>()
            // The book can change during each wait, so look at it again every time.
            while true {
                if let key = book.healthRemovals?.first(where:{ !tried.contains("remove " + $0) }) {
                    tried.insert("remove " + key)
                    if await removeFromHealth(key) { book.healthRemoved(key) }
                } else if let session = book.healthQueue.first(where:{ !tried.contains($0.healthID ?? "") }),
                          let key = session.healthID {
                    tried.insert(key)
                    if await addToHealth(session,key) { book.healthSaved(key) }
                } else { return }
            }
        }
    }
    private func addToHealth(_ session: Workout, _ key: String) async -> Bool {
        let setup = HKWorkoutConfiguration()
        setup.activityType = .traditionalStrengthTraining
        let builder = HKWorkoutBuilder(healthStore:Self.health,configuration:setup,device:.local())
        do {
            try await builder.beginCollection(at:session.started)
            // A repeated save has a later version, so Health replaces the earlier copy instead of adding another.
            try await builder.addMetadata([
                HKMetadataKeySyncIdentifier:key,
                HKMetadataKeySyncVersion:Int(Date().timeIntervalSince1970),
                HKMetadataKeyWorkoutBrandName:session.name
            ])
            try await builder.endCollection(at:max(session.started,session.ended ?? session.started))
            // Can return nothing without an error, which also means it was not saved.
            return try await builder.finishWorkout() != nil
        } catch {
            builder.discardWorkout()
            return false
        }
    }
    private func removeFromHealth(_ key: String) async -> Bool {
        let match = HKQuery.predicateForObjects(withMetadataKey:HKMetadataKeySyncIdentifier,allowedValues:[key])
        do {
            _ = try await Self.health.deleteObjects(of:.workoutType(),predicate:match)
            return true
        } catch { return (error as? HKError)?.code == .errorNoData }
    }
}
#endif
