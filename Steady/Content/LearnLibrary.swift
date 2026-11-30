import Foundation

struct Reference: Hashable, Sendable, Identifiable {
    let citation: String
    let url: String?
    var id: String { citation }
}

struct ArticleSection: Hashable, Sendable, Identifiable {
    let heading: String?
    let body: String
    var id: String { (heading ?? "") + body.prefix(24) }
}

struct LearnArticle: Hashable, Sendable, Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let symbol: String
    let minutes: Int
    let sections: [ArticleSection]
    let takeaways: [String]
    let tryThis: String
    let references: [Reference]
}

/// A small library of evidence-informed explainers. Content avoids unsupported neuroscience
/// claims and cites peer-reviewed research or clinical classifications.
enum LearnLibrary {
    static let articles: [LearnArticle] = [habits, environment, urgeSurfing, implementationIntentions, cbt, act, sleep, relapsePrevention, goalsAndDiagnoses]

    static func article(id: String) -> LearnArticle? {
        articles.first { $0.id == id }
    }

    // MARK: - Articles

    static let habits = LearnArticle(
        id: "habits",
        title: "How habits form",
        subtitle: "Cues, routines, and why repetition makes behavior automatic",
        symbol: "arrow.triangle.2.circlepath",
        minutes: 4,
        sections: [
            ArticleSection(heading: nil, body: "A habit is a behavior that has been repeated often enough in a similar context that the context itself starts to trigger it, often before you've consciously decided anything. Researchers describe this as a learned link between a cue (a time, place, mood, or device) and a response."),
            ArticleSection(heading: "The habit loop", body: "Many habits follow a simple sequence: a cue (lying in bed with your phone), a routine (scrolling, then searching), and an outcome that feels rewarding in the short term (relief, stimulation, distraction). Each repetition strengthens the cue–routine link. Over time the behavior needs less intention and more automatically follows the cue."),
            ArticleSection(heading: "Why willpower alone often isn't enough", body: "Because strong habits are triggered by context, trying to resist through effort alone can be tiring. Research suggests people who appear to have strong self-control often rely less on in-the-moment resistance and more on arranging their lives so tempting cues show up less often."),
            ArticleSection(heading: "How long does change take?", body: "In one well-known study of new everyday habits, the time to reach automaticity varied enormously, from about 18 to 254 days, with a median around 66 days. Missing a single day did not meaningfully derail habit formation. There is no magic number like 21 or 90 days."),
            ArticleSection(heading: "Changing a habit", body: "Useful levers include: disrupting the cue (changing the environment), adding friction to the old routine, planning a specific alternative response, and repeating the new response in the same context until it starts to feel automatic."),
        ],
        takeaways: [
            "Habits are cue-driven and become automatic through repetition.",
            "Changing the context is often more effective than relying on willpower.",
            "Habit change takes weeks to months and varies a lot between people. Occasional slips don't undo it.",
        ],
        tryThis: "Write down the last three times you had a strong urge. What was the time, the place, and what were you doing just before? Look for a shared cue.",
        references: [
            Reference(citation: "Wood, W., & Neal, D. T. (2007). A new look at habits and the habit–goal interface. Psychological Review, 114(4), 843–863.", url: "https://doi.org/10.1037/0033-295X.114.4.843"),
            Reference(citation: "Lally, P., van Jaarsveld, C. H. M., Potts, H. W. W., & Wardle, J. (2010). How are habits formed: Modelling habit formation in the real world. European Journal of Social Psychology, 40(6), 998–1009.", url: "https://doi.org/10.1002/ejsp.674"),
            Reference(citation: "Wood, W., & Rünger, D. (2016). Psychology of habit. Annual Review of Psychology, 67, 289–314.", url: "https://doi.org/10.1146/annurev-psych-122414-033417"),
        ]
    )

    static let environment = LearnArticle(
        id: "environment",
        title: "Triggers and your environment",
        subtitle: "Stimulus control: shaping the cues around you",
        symbol: "house",
        minutes: 4,
        sections: [
            ArticleSection(heading: nil, body: "Triggers are the internal and external cues that tend to come before a behavior. External triggers include places (bed, bathroom), times (late at night), and devices or apps. Internal triggers include emotions like boredom, stress, loneliness, or tiredness."),
            ArticleSection(heading: "Stimulus control", body: "Stimulus control is a behavioral technique with a long history in clinical psychology, including in insomnia treatment, where the bed is reserved for sleep. The idea is to reduce exposure to cues linked to the old habit and strengthen cues linked to the new one."),
            ArticleSection(heading: "Practical examples", body: "• Charge your phone outside the bedroom at night.\n• Move or delete apps that often lead to explicit content, or use content filters.\n• Use devices in shared or well-lit spaces when you're vulnerable.\n• Leave the room when an urge starts. A new room means new cues.\n• Keep alternatives within reach: a book on the nightstand, shoes by the door."),
            ArticleSection(heading: "Times of change", body: "Research on \"habit discontinuity\" suggests that life changes such as moving, a new job, or a new routine can be good moments to build new habits, because old cues are temporarily disrupted."),
            ArticleSection(heading: "Internal triggers", body: "You can't remove emotions, but you can plan for them. If boredom or loneliness is a common trigger, the most effective step may be addressing that need directly, with connection, rest, or engaging activities, rather than only resisting the urge."),
        ],
        takeaways: [
            "Triggers can be places, times, devices, or emotions.",
            "Reducing exposure to cues makes the old habit less likely to start.",
            "Address the need behind internal triggers, not just the urge.",
        ],
        tryThis: "Pick one environmental change you can make today, like where your phone charges, and keep it for one week.",
        references: [
            Reference(citation: "Bootzin, R. R. (1972). Stimulus control treatment for insomnia. Proceedings of the American Psychological Association, 7, 395–396.", url: nil),
            Reference(citation: "Verplanken, B., & Wood, W. (2006). Interventions to break and create consumer habits. Journal of Public Policy & Marketing, 25(1), 90–103.", url: "https://doi.org/10.1509/jppm.25.1.90"),
            Reference(citation: "Wood, W., & Rünger, D. (2016). Psychology of habit. Annual Review of Psychology, 67, 289–314.", url: "https://doi.org/10.1146/annurev-psych-122414-033417"),
        ]
    )

    static let urgeSurfing = LearnArticle(
        id: "urge-surfing",
        title: "Urge surfing",
        subtitle: "Observing an urge without acting on it",
        symbol: "water.waves",
        minutes: 5,
        sections: [
            ArticleSection(heading: nil, body: "Urge surfing is a mindfulness technique developed within relapse-prevention research by G. Alan Marlatt and colleagues. Instead of fighting an urge or giving in to it, you observe it with curiosity, like a wave that rises, peaks, and eventually falls."),
            ArticleSection(heading: "Why not just push it away?", body: "Trying hard not to think about something can make the thought come back more often, an effect shown in classic thought-suppression experiments. Urge surfing takes a different approach: let the urge be there, notice it in detail, and choose your action separately."),
            ArticleSection(heading: "How to do it", body: "1. Pause and notice the urge. Rate it from 0 to 10.\n2. Breathe slowly, with a longer exhale.\n3. Find where you feel it in your body.\n4. Describe the sensations without judging them: tight, warm, restless.\n5. Watch how they change over a few minutes.\n6. When you're ready, choose an action that fits your goals."),
            ArticleSection(heading: "What the research shows", body: "Brief urge-surfing instruction has been studied mostly with smoking and substance use. For example, a brief mindfulness-based intervention reduced the number of cigarettes smoked in a week-long follow-up, even though cravings themselves were not reduced. Mindfulness-based relapse prevention has also shown benefits in longer-term clinical trials for substance use. Research on sexual behavior specifically is more limited, so think of this as a promising, low-risk skill rather than a proven cure."),
            ArticleSection(heading: "A realistic expectation", body: "The goal isn't to make urges disappear. Even when the urge stays, you can still choose your response. Many people find the urge becomes more manageable with practice."),
        ],
        takeaways: [
            "Urges usually rise, peak, and pass. Observing them can weaken the automatic link to action.",
            "Suppressing thoughts can backfire. Acceptance with chosen action often works better.",
            "Evidence is strongest in smoking and substance use. It's a reasonable, low-risk skill to try here.",
        ],
        tryThis: "Next time you notice an urge, start the guided exercise from the Manage Urges tab, even for just three minutes, and compare your rating before and after.",
        references: [
            Reference(citation: "Bowen, S., & Marlatt, A. (2009). Surfing the urge: Brief mindfulness-based intervention for college student smokers. Psychology of Addictive Behaviors, 23(4), 666–671.", url: "https://doi.org/10.1037/a0017074"),
            Reference(citation: "Bowen, S., Witkiewitz, K., Clifasefi, S. L., et al. (2014). Relative efficacy of mindfulness-based relapse prevention, standard relapse prevention, and treatment as usual for substance use disorders: A randomized clinical trial. JAMA Psychiatry, 71(5), 547–556.", url: "https://doi.org/10.1001/jamapsychiatry.2013.4546"),
            Reference(citation: "Wegner, D. M., Schneider, D. J., Carter, S. R., & White, T. L. (1987). Paradoxical effects of thought suppression. Journal of Personality and Social Psychology, 53(1), 5–13.", url: "https://doi.org/10.1037/0022-3514.53.1.5"),
            Reference(citation: "Zaccaro, A., Piarulli, A., Laurino, M., et al. (2018). How breath-control can change your life: A systematic review on psycho-physiological correlates of slow breathing. Frontiers in Human Neuroscience, 12, 353.", url: "https://doi.org/10.3389/fnhum.2018.00353"),
        ]
    )

    static let implementationIntentions = LearnArticle(
        id: "if-then",
        title: "If–Then planning",
        subtitle: "Implementation intentions: deciding in advance",
        symbol: "arrow.branch",
        minutes: 3,
        sections: [
            ArticleSection(heading: nil, body: "An implementation intention is a plan in the form \"If situation X happens, then I will do Y.\" Psychologist Peter Gollwitzer's research showed that linking a specific situation to a specific response makes it more likely you'll act as intended when the moment arrives."),
            ArticleSection(heading: "Why it works", body: "Specific plans make the situation easier to notice and the response more automatic. The decision is made ahead of time in a calm moment, so you're not deciding from scratch when an urge is strong. A meta-analysis of 94 independent tests found a medium-to-large effect on goal attainment."),
            ArticleSection(heading: "Writing good plans", body: "• Make the IF specific: a time, place, or feeling you can recognize (\"If I'm in bed and reach for my phone after 11 PM…\").\n• Make the THEN concrete and doable (\"…then I'll put it on the desk and read for 10 minutes\").\n• Plan for your most common triggers first.\n• Review and adjust plans after a setback. A plan that didn't work is useful information."),
        ],
        takeaways: [
            "Decide in advance: if [situation], then [specific action].",
            "Specific triggers and concrete actions work best.",
            "Plans are tools to refine, not tests to pass.",
        ],
        tryThis: "Write one If–Then plan for your most common trigger. Insights can tell you which trigger that is.",
        references: [
            Reference(citation: "Gollwitzer, P. M. (1999). Implementation intentions: Strong effects of simple plans. American Psychologist, 54(7), 493–503.", url: "https://doi.org/10.1037/0003-066X.54.7.493"),
            Reference(citation: "Gollwitzer, P. M., & Sheeran, P. (2006). Implementation intentions and goal achievement: A meta-analysis of effects and processes. Advances in Experimental Social Psychology, 38, 69–119.", url: "https://doi.org/10.1016/S0065-2601(06)38002-1"),
        ]
    )

    static let cbt = LearnArticle(
        id: "cbt",
        title: "CBT basics",
        subtitle: "How thoughts, feelings, and actions connect",
        symbol: "brain.head.profile",
        minutes: 4,
        sections: [
            ArticleSection(heading: nil, body: "Cognitive Behavioral Therapy (CBT) is one of the most researched forms of psychological treatment. A core idea is that situations, thoughts, emotions, bodily sensations, and behaviors influence each other. Changing one part, especially thoughts and behaviors, can change the others."),
            ArticleSection(heading: "Spotting the chain", body: "A typical chain might look like: Situation (alone, late, tired) → Thought (\"I deserve a break, it won't matter\") → Feeling (restless, low) → Behavior. Writing out the chain after an urge or setback helps you find the points where you could step in."),
            ArticleSection(heading: "Permission-giving thoughts", body: "Thoughts like \"just this once\", \"I've already blown it\", or \"I can't sleep anyway\" often appear right before acting. You don't need to argue with every thought, but recognizing familiar ones as patterns makes them less persuasive."),
            ArticleSection(heading: "Behavioral tools", body: "CBT also uses practical behavior change: self-monitoring (what this app's logging supports), scheduling meaningful activities, problem-solving, and gradually changing routines."),
            ArticleSection(heading: "A note on effectiveness", body: "A large review of meta-analyses found CBT effective across many problems, though effects vary by condition. If you're struggling, a licensed therapist can tailor CBT to you in ways a self-help app cannot."),
        ],
        takeaways: [
            "Situations, thoughts, feelings, and actions form chains you can learn to see.",
            "Recognize recurring \"permission-giving\" thoughts as patterns.",
            "Self-monitoring and planned activities are core CBT tools.",
        ],
        tryThis: "In your next reflection, write the chain: situation → thought → feeling → action. Where could you step in?",
        references: [
            Reference(citation: "Hofmann, S. G., Asnaani, A., Vonk, I. J. J., Sawyer, A. T., & Fang, A. (2012). The efficacy of cognitive behavioral therapy: A review of meta-analyses. Cognitive Therapy and Research, 36(5), 427–440.", url: "https://doi.org/10.1007/s10608-012-9476-1"),
            Reference(citation: "Beck, J. S. (2020). Cognitive Behavior Therapy: Basics and Beyond (3rd ed.). Guilford Press.", url: nil),
        ]
    )

    static let act = LearnArticle(
        id: "act",
        title: "ACT and acceptance",
        subtitle: "Making room for urges while acting on your values",
        symbol: "leaf",
        minutes: 4,
        sections: [
            ArticleSection(heading: nil, body: "Acceptance and Commitment Therapy (ACT) aims to build psychological flexibility: the ability to notice difficult thoughts and feelings without being run by them, and to keep taking steps toward what matters to you."),
            ArticleSection(heading: "Acceptance isn't approval", body: "Accepting an urge means allowing it to be present, without fighting it or obeying it. It doesn't mean liking it or giving in. Struggling hard against an urge can keep your attention locked on it."),
            ArticleSection(heading: "Defusion", body: "Defusion means seeing thoughts as thoughts. Instead of \"I need this\", try \"I'm having the thought that I need this.\" The words stay the same, but there's more space between you and them."),
            ArticleSection(heading: "Values", body: "Values are what you want your life to be about, such as connection, health, creativity, or honesty. They give direction when an urge pulls the other way. Ask: \"What would the person I want to be do in the next ten minutes?\""),
            ArticleSection(heading: "Research", body: "ACT has a broad evidence base across many conditions. Small studies, including a randomized trial, have examined ACT for problematic pornography viewing and found reductions in viewing. These were small samples, so results should be interpreted with care."),
        ],
        takeaways: [
            "You can make room for an urge and still choose your actions.",
            "\"I'm having the thought that…\" creates distance from urges.",
            "Values guide choices better than rules alone.",
        ],
        tryThis: "Write down three values that matter to you. Next time an urge shows up, ask which small action serves one of them.",
        references: [
            Reference(citation: "Hayes, S. C., Luoma, J. B., Bond, F. W., Masuda, A., & Lillis, J. (2006). Acceptance and commitment therapy: Model, processes and outcomes. Behaviour Research and Therapy, 44(1), 1–25.", url: "https://doi.org/10.1016/j.brat.2005.06.006"),
            Reference(citation: "Twohig, M. P., & Crosby, J. M. (2010). Acceptance and commitment therapy as a treatment for problematic internet pornography viewing. Behavior Therapy, 41(3), 285–295.", url: "https://doi.org/10.1016/j.beth.2009.06.001"),
            Reference(citation: "Crosby, J. M., & Twohig, M. P. (2016). Acceptance and commitment therapy for problematic internet pornography use: A randomized trial. Behavior Therapy, 47(3), 355–366.", url: "https://doi.org/10.1016/j.beth.2016.02.001"),
        ]
    )

    static let sleep = LearnArticle(
        id: "sleep",
        title: "Sleep and self-regulation",
        subtitle: "Why evenings matter",
        symbol: "moon.stars",
        minutes: 4,
        sections: [
            ArticleSection(heading: nil, body: "For many people, urges show up most at night: tired, alone, with a phone in bed. Being tired makes it harder to manage emotions and to stick with plans, and late-night screen use can cut into sleep. This can become a cycle."),
            ArticleSection(heading: "How much sleep?", body: "Expert consensus recommends that adults regularly sleep 7 or more hours per night. Individual needs vary."),
            ArticleSection(heading: "Sleep and self-control", body: "Studies link poor or insufficient sleep with lower self-control and more difficulty regulating emotions. These findings are mostly correlational, and sleep is one factor among many, but it's a practical place to start."),
            ArticleSection(heading: "A wind-down routine", body: "• Stop stimulating entertainment about an hour before bed.\n• Put the phone away, ideally outside the bedroom, about 30 minutes before.\n• Use a consistent sequence like hygiene, dim lights, or reading so the routine itself becomes a cue for sleep.\n• If you're awake and restless in bed for a long time, get up, do something calm elsewhere, and come back when sleepy."),
            ArticleSection(heading: "Keep expectations realistic", body: "Evidence for individual sleep-hygiene tips is mixed. They work best as part of a consistent routine, and persistent insomnia deserves professional assessment. Cognitive behavioral therapy for insomnia (CBT-I) is the recommended first-line treatment for chronic insomnia."),
        ],
        takeaways: [
            "Tiredness and late-night phone use are common risk factors for urges.",
            "Most adults need 7+ hours of sleep.",
            "A consistent wind-down routine creates cues for sleep.",
        ],
        tryThis: "Use the Night Routine tab for seven nights and check in each morning with your sleep hours. Insights will show whether sleep and urges are linked for you.",
        references: [
            Reference(citation: "Watson, N. F., Badr, M. S., Belenky, G., et al. (2015). Recommended amount of sleep for a healthy adult: A joint consensus statement of the American Academy of Sleep Medicine and Sleep Research Society. Sleep, 38(6), 843–844.", url: "https://doi.org/10.5665/sleep.4716"),
            Reference(citation: "Pilcher, J. J., Morris, D. M., Donnelly, J., & Feigl, H. B. (2015). Interactions between sleep habits and self-control. Frontiers in Human Neuroscience, 9, 284.", url: "https://doi.org/10.3389/fnhum.2015.00284"),
            Reference(citation: "Irish, L. A., Kline, C. E., Gunn, H. E., Buysse, D. J., & Hall, M. H. (2015). The role of sleep hygiene in promoting public health: A review of empirical evidence. Sleep Medicine Reviews, 22, 23–36.", url: "https://doi.org/10.1016/j.smrv.2014.10.001"),
            Reference(citation: "Qaseem, A., Kansagara, D., Forciea, M. A., Cooke, M., & Denberg, T. D. (2016). Management of chronic insomnia disorder in adults: A clinical practice guideline from the American College of Physicians. Annals of Internal Medicine, 165(2), 125–133.", url: "https://doi.org/10.7326/M15-2175"),
        ]
    )

    static let relapsePrevention = LearnArticle(
        id: "relapse-prevention",
        title: "Relapse prevention",
        subtitle: "Setbacks as information, not failure",
        symbol: "arrow.uturn.forward",
        minutes: 5,
        sections: [
            ArticleSection(heading: nil, body: "Relapse prevention is a cognitive-behavioral approach developed by G. Alan Marlatt and colleagues. It treats change as a process that often includes lapses, and focuses on learning from high-risk situations instead of seeing any slip as total failure."),
            ArticleSection(heading: "The abstinence violation effect", body: "After a lapse, many people think \"I've ruined everything, so it doesn't matter anymore.\" Marlatt called this the abstinence violation effect. Combined with guilt and self-blame, it can turn a single lapse into a longer relapse. This is why Steady never wipes your history after a setback."),
            ArticleSection(heading: "Lapse vs. relapse", body: "A lapse is a single event. A relapse is a return to the old pattern. How you respond to a lapse matters: getting curious about what happened and restarting right away makes a full relapse less likely."),
            ArticleSection(heading: "High-risk situations", body: "Common high-risk situations include negative emotions, being alone, fatigue, and easy access to cues. Mapping your own high-risk situations, and preparing coping responses for them, is the core of relapse prevention."),
            ArticleSection(heading: "Self-compassion helps", body: "Experiments suggest that responding to a mistake with self-compassion rather than harsh self-criticism can increase motivation to improve. Kindness isn't letting yourself off the hook. It keeps you engaged with your goal."),
        ],
        takeaways: [
            "A lapse is a moment, not a verdict.",
            "\"I've already blown it\" thinking turns lapses into relapses. Notice it.",
            "Learn from the situation, adjust your plan, and restart right away.",
        ],
        tryThis: "If you have a setback, use the guided reflection. It takes about three minutes and ends with an updated plan.",
        references: [
            Reference(citation: "Marlatt, G. A., & Donovan, D. M. (Eds.). (2005). Relapse Prevention: Maintenance Strategies in the Treatment of Addictive Behaviors (2nd ed.). Guilford Press.", url: nil),
            Reference(citation: "Larimer, M. E., Palmer, R. S., & Marlatt, G. A. (1999). Relapse prevention: An overview of Marlatt's cognitive-behavioral model. Alcohol Research & Health, 23(2), 151–160.", url: "https://pmc.ncbi.nlm.nih.gov/articles/PMC6760427/"),
            Reference(citation: "Witkiewitz, K., & Marlatt, G. A. (2004). Relapse prevention for alcohol and drug problems: That was Zen, this is Tao. American Psychologist, 59(4), 224–235.", url: "https://doi.org/10.1037/0003-066X.59.4.224"),
            Reference(citation: "Breines, J. G., & Chen, S. (2012). Self-compassion increases self-improvement motivation. Personality and Social Psychology Bulletin, 38(9), 1133–1143.", url: "https://doi.org/10.1177/0146167212445599"),
        ]
    )

    static let goalsAndDiagnoses = LearnArticle(
        id: "goals-and-diagnoses",
        title: "Personal goals vs. clinical concerns",
        subtitle: "What this app is, and when to seek professional help",
        symbol: "stethoscope",
        minutes: 4,
        sections: [
            ArticleSection(heading: nil, body: "Masturbation is a common, normal part of human sexuality and isn't, in itself, considered medically harmful. Choosing to change how often you do it, or to stop using pornography, is a valid personal goal. It doesn't mean something is wrong with you."),
            ArticleSection(heading: "Clinical definitions", body: "The World Health Organization's ICD-11 includes Compulsive Sexual Behaviour Disorder (6C72). It describes a persistent pattern, over six months or more, of failing to control intense, repetitive sexual impulses, resulting in repetitive behavior that causes marked distress or significant impairment in important areas of life. ICD-11 notes that distress coming entirely from moral judgments or disapproval of sexual behavior is not, on its own, enough for the diagnosis."),
            ArticleSection(heading: "Moral incongruence", body: "Research shows that some people feel their pornography use is a problem largely because it conflicts with their values, independent of how much they use it. That conflict is real and worth working through, and knowing about it can reduce unnecessary shame."),
            ArticleSection(heading: "What Steady is", body: "Steady is a self-management tool built on evidence-informed techniques. It doesn't diagnose or treat any condition, and it isn't a substitute for professional care."),
            ArticleSection(heading: "When to reach out", body: "Consider talking to a doctor or licensed mental health professional if:\n• the behavior feels out of control despite repeated efforts,\n• it's harming your relationships, work, study, or health,\n• you're experiencing significant distress, anxiety, or low mood,\n• you're using it to cope with trauma or overwhelming feelings.\n\nIf you ever have thoughts of harming yourself, contact local emergency services or a crisis line right away."),
        ],
        takeaways: [
            "Masturbation isn't inherently harmful. Your goals are personal and valid.",
            "Clinical diagnoses require marked distress or impairment, not just moral conflict.",
            "Steady is a self-help tool. Professional support is a strong, practical option.",
        ],
        tryThis: "Ask yourself: what would \"better\" look like for me in three months? Write it as a personal goal, not a rule.",
        references: [
            Reference(citation: "World Health Organization. (2019/2022). ICD-11 for Mortality and Morbidity Statistics: 6C72 Compulsive sexual behaviour disorder.", url: "https://icd.who.int/browse11"),
            Reference(citation: "Kraus, S. W., Krueger, R. B., Briken, P., et al. (2018). Compulsive sexual behaviour disorder in the ICD-11. World Psychiatry, 17(1), 109–110.", url: "https://doi.org/10.1002/wps.20499"),
            Reference(citation: "Grubbs, J. B., Perry, S. L., Wilt, J. A., & Reid, R. C. (2019). Pornography problems due to moral incongruence: An integrative model with a systematic review and meta-analysis. Archives of Sexual Behavior, 48(2), 397–415.", url: "https://doi.org/10.1007/s10508-018-1248-x"),
        ]
    )
}
