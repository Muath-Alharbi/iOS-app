import SwiftUI

struct LearnLibraryView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Short, evidence-informed explainers. Each one cites the research it draws on.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 4)

                ForEach(LearnLibrary.articles) { article in
                    NavigationLink {
                        ArticleView(article: article)
                    } label: {
                        HStack(alignment: .top, spacing: 14) {
                            IconBadge(symbol: article.symbol, tint: Theme.lavender, size: 42)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(article.title)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text(article.subtitle)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)
                                Text("\(article.minutes) min read")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .card(padding: 16)
                    }
                    .buttonStyle(PressableStyle())
                }

                Text("Steady is a self-help tool and doesn't replace professional care.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .padding(.top, 8)
            }
            .padding()
        }
        .screenBackground()
        .navigationTitle("Learn")
    }
}

struct ArticleView: View {
    let article: LearnArticle

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    IconBadge(symbol: article.symbol, tint: Theme.lavender, size: 52)
                    Text(article.title)
                        .font(.largeTitle.weight(.semibold))
                    Text(article.subtitle)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    Text("\(article.minutes) min read")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                ForEach(article.sections) { section in
                    VStack(alignment: .leading, spacing: 8) {
                        if let heading = section.heading {
                            Text(heading)
                                .font(.title3.weight(.semibold))
                                .accessibilityAddTraits(.isHeader)
                        }
                        Text(section.body)
                            .font(.body)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Key takeaways")
                        .font(.headline)
                    ForEach(article.takeaways, id: \.self) { takeaway in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.accent)
                                .accessibilityHidden(true)
                            Text(takeaway)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .font(.subheadline)
                    }
                }
                .card()

                VStack(alignment: .leading, spacing: 8) {
                    Label("Try this", systemImage: "lightbulb")
                        .font(.headline)
                        .foregroundStyle(Theme.amber)
                    Text(article.tryThis)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .card()

                VStack(alignment: .leading, spacing: 12) {
                    Text("References")
                        .font(.headline)
                    ForEach(article.references) { reference in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(reference.citation)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .textSelection(.enabled)
                            if let urlString = reference.url, let url = URL(string: urlString) {
                                Link(destination: url) {
                                    Label("Open source", systemImage: "arrow.up.right.square")
                                        .font(.caption.weight(.semibold))
                                }
                            }
                        }
                    }
                    Text("Links open in your browser. Steady itself makes no network requests.")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .card()
            }
            .padding()
        }
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { LearnLibraryView() }
        .previewEnvironment()
}
