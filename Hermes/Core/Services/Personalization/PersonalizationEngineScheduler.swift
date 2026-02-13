//
//  PersonalizationEngineScheduler.swift
//  Hermes
//
//  Created for Phase 16: Personalization & Data Engine.
//
//  Manages background task scheduling for periodic personalization
//  recalculation. Uses BGProcessingTaskRequest to schedule overnight
//  recalculation when the device is charging and connected to power.
//

import Foundation
import BackgroundTasks
import os.log

// MARK: - Personalization Engine Scheduler

/// Schedules and handles background recalculation tasks for the
/// PersonalizationEngine.
///
/// Registers a `BGProcessingTaskRequest` that runs the full
/// recalculation pipeline during overnight charging. If background
/// execution isn't available (e.g., on first launch), falls back
/// to foreground recalculation triggered by `HermesApp.task`.
///
/// ## Background Task Lifecycle
///
/// 1. **Registration**: Called once at app launch via `registerTask()`
/// 2. **Scheduling**: Scheduled after each completed recalculation
/// 3. **Execution**: System wakes the app to run the task handler
/// 4. **Re-scheduling**: Handler schedules next occurrence on completion
///
/// - SeeAlso: `PersonalizationEngine` for the recalculation logic
/// - SeeAlso: `AppConstants.BackgroundTask.personalizationRecalculation`
@MainActor
final class PersonalizationEngineScheduler {

    // MARK: - Shared Instance

    static let shared = PersonalizationEngineScheduler()

    // MARK: - Properties

    private let taskIdentifier = AppConstants.BackgroundTask.personalizationRecalculation

    // MARK: - Initialization

    private init() {}

    // MARK: - Registration

    /// Registers the background processing task with the system.
    ///
    /// Must be called before the end of app launch (in `HermesApp.init`
    /// or `application(_:didFinishLaunchingWithOptions:)`).
    func registerTask() {
        let identifier = taskIdentifier

        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: identifier,
            using: nil
        ) { [weak self] task in
            guard let processingTask = task as? BGProcessingTask else { return }
            Task { @MainActor in
                await self?.handleBackgroundTask(processingTask)
            }
        }

        Logger.personalization.info("Registered background personalization task: \(identifier)")
    }

    // MARK: - Scheduling

    /// Schedules the next background recalculation.
    ///
    /// Requests execution no earlier than 12 hours from now.
    /// Prefers charging + Wi-Fi conditions.
    func scheduleNextRecalculation() {
        let request = BGProcessingTaskRequest(identifier: taskIdentifier)
        request.earliestBeginDate = Calendar.current.date(
            byAdding: .hour,
            value: 12,
            to: .now
        )
        request.requiresNetworkConnectivity = false
        request.requiresExternalPower = true // Run during charging

        do {
            try BGTaskScheduler.shared.submit(request)
            Logger.personalization.info("Scheduled next personalization recalculation")
        } catch {
            Logger.personalization.error("Failed to schedule personalization task: \(error.localizedDescription)")
        }
    }

    // MARK: - Task Handling

    /// Handles the background processing task.
    private func handleBackgroundTask(_ task: BGProcessingTask) async {
        Logger.personalization.info("Background personalization task started")

        // Set up expiration handler
        task.expirationHandler = {
            Logger.personalization.warning("Background personalization task expired")
        }

        // Run recalculation
        guard let context = PersistenceController.shared.mainContext else {
            Logger.personalization.warning("Background personalization task skipped — no context available")
            task.setTaskCompleted(success: false)
            return
        }
        await PersonalizationEngine.shared.runRecalculation(modelContext: context)

        // Schedule next occurrence
        scheduleNextRecalculation()

        // Mark as complete
        task.setTaskCompleted(success: true)
        Logger.personalization.info("Background personalization task completed successfully")
    }
}
