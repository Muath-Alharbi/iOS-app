import Foundation
import Testing
@testable import Steady

@Suite("Content and configuration")
struct ContentTests {
    @Test func urgeSurfingPhasesAreOrderedAndFitDuration() {
        let starts = UrgeSurfingScript.phases.map(\.start)
        #expect(starts == starts.sorted())
        #expect(starts.first == 0)
        #expect((starts.last ?? .infinity) < UrgeSurfingScript.duration)
        #expect(UrgeSurfingScript.duration == 600, "The guided exercise is 10 minutes")
        #expect(UrgeSurfingScript.phases.contains { $0.asksForRating })
    }

    @Test func phaseLookup() {
        #expect(UrgeSurfingScript.phaseIndex(at: 0) == 0)
        #expect(UrgeSurfingScript.phase(at: 44).title == "Arrive")
        #expect(UrgeSurfingScript.phase(at: 45).title == "Breathe")
        #expect(UrgeSurfingScript.phase(at: 10_000).title == UrgeSurfingScript.phases.last?.title)
    }

    @Test func messageOfTheDayIsStableWithinADay() {
        let calendar = TestCalendar.make()
        let morning = TestCalendar.time(day: 0, hour: 7, calendar: calendar)
        let evening = TestCalendar.time(day: 0, hour: 22, calendar: calendar)
        let tomorrow = TestCalendar.time(day: 1, hour: 7, calendar: calendar)
        #expect(MotivationLibrary.message(for: morning, calendar: calendar) == MotivationLibrary.message(for: evening, calendar: calendar))
        #expect(MotivationLibrary.message(for: morning, calendar: calendar) != MotivationLibrary.message(for: tomorrow, calendar: calendar))
    }

    /// Guards the app's core content principles: no shame language and no unsupported
    /// physiological promises in encouragement or educational text.
    @Test func contentAvoidsUnsupportedClaimsAndShame() {
        let banned = ["dopamine", "testosterone", "reboot", "nofap", "disgusting", "shameful", "weak-willed", "sinful", "guaranteed"]
        var corpus = MotivationLibrary.messages.map(\.text)
        corpus += UrgeSurfingScript.phases.map(\.guidance)
        for article in LearnLibrary.articles {
            corpus += article.sections.map(\.body) + article.takeaways + [article.tryThis, article.title, article.subtitle]
        }
        for text in corpus {
            for word in banned {
                #expect(!text.lowercased().contains(word), "Found \"\(word)\" in: \(text.prefix(80))")
            }
        }
    }

    @Test func libraryIsCompleteAndReferenced() {
        let ids = LearnLibrary.articles.map(\.id)
        #expect(Set(ids).count == ids.count, "Article IDs must be unique")
        for required in ["habits", "environment", "urge-surfing", "cbt", "act", "sleep", "relapse-prevention", "if-then", "goals-and-diagnoses"] {
            #expect(LearnLibrary.article(id: required) != nil, "Missing article \(required)")
        }
        for article in LearnLibrary.articles {
            #expect(!article.references.isEmpty, "\(article.id) needs references")
            for reference in article.references {
                if let url = reference.url {
                    let parsed = URL(string: url)
                    #expect(parsed?.scheme == "https", "Reference URLs must be https: \(url)")
                }
            }
        }
    }

    @Test func clockTimeRoundTrips() {
        let calendar = TestCalendar.make()
        let day = TestCalendar.day(0, calendar: calendar)
        let date = ClockTime.date(fromMinutes: 23 * 60 + 15, on: day, calendar: calendar)
        #expect(ClockTime.minutes(from: date, calendar: calendar) == 23 * 60 + 15)
        #expect(ClockTime.components(fromMinutes: -30) == DateComponents(hour: 23, minute: 30), "Before midnight wraps around")
        #expect(ClockTime.components(fromMinutes: 1440 + 5) == DateComponents(hour: 0, minute: 5))
    }

    @Test func defaultRoutineMatchesSpecification() {
        let minutes = RoutineStep.defaults.map(\.minutesBefore)
        #expect(minutes == [60, 30, 15, 0], "60 min: stop entertainment, 30: phone away, 15: hygiene, bedtime")
        #expect(Set(RoutineStep.defaults.map(\.id)).count == RoutineStep.defaults.count)
    }

    @Test func goalSummaryReflectsChoices() {
        var goal = GoalConfiguration.default
        #expect(goal.summary == "Avoid pornography")
        goal.masturbationGoal = .reduce
        goal.weeklyLimit = 3
        #expect(goal.summary == "Avoid pornography · Masturbation at most 3× per week")
        goal.avoidPornography = false
        goal.masturbationGoal = .notTracked
        #expect(goal.summary == "Build healthier routines")
    }

    @Test func everyTriggerHasAPlanTemplate() {
        for trigger in UrgeTrigger.allCases {
            #expect(!trigger.planTemplate.situation.isEmpty)
            #expect(!trigger.planTemplate.response.isEmpty)
            #expect(!trigger.suggestion.isEmpty)
        }
    }
}
