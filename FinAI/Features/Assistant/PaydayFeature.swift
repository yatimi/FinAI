//
//  PaydayFeature.swift
//  FinAI
//
//  Created by Tommy on 31.12.26.
//

import ComposableArchitecture
import Foundation

@Reducer
struct PaydayFeature {
    @ObservableState
    struct State: Equatable {
        let calendar: Calendar
        let tomorrow: Date
        var draft: PaydayDraft
        var result: PaydayDraft.Result?
        var invalid = false
    }

    enum Action: BindableAction, Equatable {
        case binding(BindingAction<State>)
        case calculateTapped
    }

    @Dependency(\.date.now) var now
    @Dependency(\.locale) var locale

    var body: some ReducerOf<Self> {
        BindingReducer()
            .onChange(of: \.draft) { _, _ in
                Reduce { state, _ in
                    state.result = nil
                    state.invalid = false
                    return .none
                }
            }
        Reduce { state, action in
            switch action {
            case .binding:
                break
            case .calculateTapped:
                state.invalid = false
                state.result = nil
                do {
                    state.result = try state.draft.calculate(on: now, calendar: state.calendar, locale: locale)
                } catch {
                    state.invalid = true
                }
            }
            return .none
        }
    }
}
