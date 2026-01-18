import Foundation

// MARK: - Project Template

struct ProjectTemplate: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String
    let description: String
    let category: TemplateCategory
    let icon: String
    let color: String
    let scaffoldingCommands: [String]
    let recommendedAgents: [AgentType]
    let defaultStructure: [String]
    let dependencies: [String]
    let configFiles: [TemplateFile]

    init(
        id: UUID = UUID(),
        name: String,
        description: String,
        category: TemplateCategory,
        icon: String,
        color: String,
        scaffoldingCommands: [String],
        recommendedAgents: [AgentType],
        defaultStructure: [String] = [],
        dependencies: [String] = [],
        configFiles: [TemplateFile] = []
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.category = category
        self.icon = icon
        self.color = color
        self.scaffoldingCommands = scaffoldingCommands
        self.recommendedAgents = recommendedAgents
        self.defaultStructure = defaultStructure
        self.dependencies = dependencies
        self.configFiles = configFiles
    }
}

enum TemplateCategory: String, Codable, CaseIterable {
    case web = "Web"
    case mobile = "Mobile"
    case backend = "Backend"
    case cli = "CLI"
    case fullstack = "Full Stack"
    case library = "Library"
    case other = "Other"

    var icon: String {
        switch self {
        case .web: return "globe"
        case .mobile: return "iphone"
        case .backend: return "server.rack"
        case .cli: return "terminal"
        case .fullstack: return "square.stack.3d.up"
        case .library: return "books.vertical"
        case .other: return "folder"
        }
    }
}

struct TemplateFile: Identifiable, Codable, Hashable {
    let id: UUID
    let path: String
    let content: String
    let isRequired: Bool

    init(id: UUID = UUID(), path: String, content: String, isRequired: Bool = true) {
        self.id = id
        self.path = path
        self.content = content
        self.isRequired = isRequired
    }
}

// MARK: - Template Registry

@MainActor
class TemplateRegistry: ObservableObject {
    static let shared = TemplateRegistry()

    @Published var templates: [ProjectTemplate] = []
    @Published var customTemplates: [ProjectTemplate] = []

    private init() {
        loadBuiltInTemplates()
        loadCustomTemplates()
    }

    var allTemplates: [ProjectTemplate] {
        templates + customTemplates
    }

    func templates(for category: TemplateCategory) -> [ProjectTemplate] {
        allTemplates.filter { $0.category == category }
    }

    func template(named name: String) -> ProjectTemplate? {
        allTemplates.first { $0.name.lowercased() == name.lowercased() }
    }

    // MARK: - Built-in Templates

    private func loadBuiltInTemplates() {
        templates = [
            // Web Templates
            reactTemplate,
            nextjsTemplate,
            vueTemplate,
            svelteTemplate,

            // Backend Templates
            nodeExpressTemplate,
            fastAPITemplate,
            goAPITemplate,
            rustActixTemplate,

            // CLI Templates
            nodeCLITemplate,
            pythonCLITemplate,
            rustCLITemplate,

            // Mobile Templates
            reactNativeTemplate,
            flutterTemplate,

            // Full Stack Templates
            t3StackTemplate,
            mernTemplate,

            // Library Templates
            npmPackageTemplate,
            pythonPackageTemplate
        ]
    }

    // MARK: - React Template

    private var reactTemplate: ProjectTemplate {
        ProjectTemplate(
            name: "React App",
            description: "Modern React application with Vite, TypeScript, and Tailwind CSS",
            category: .web,
            icon: "atom",
            color: "blue",
            scaffoldingCommands: [
                "npm create vite@latest . -- --template react-ts",
                "npm install",
                "npm install -D tailwindcss postcss autoprefixer",
                "npx tailwindcss init -p"
            ],
            recommendedAgents: [.lead, .qa, .documentation],
            defaultStructure: [
                "src/",
                "src/components/",
                "src/hooks/",
                "src/pages/",
                "src/utils/",
                "src/types/",
                "public/"
            ],
            dependencies: ["node", "npm"],
            configFiles: [
                TemplateFile(
                    path: "tailwind.config.js",
                    content: """
                    /** @type {import('tailwindcss').Config} */
                    export default {
                      content: [
                        "./index.html",
                        "./src/**/*.{js,ts,jsx,tsx}",
                      ],
                      theme: {
                        extend: {},
                      },
                      plugins: [],
                    }
                    """
                )
            ]
        )
    }

    // MARK: - Next.js Template

    private var nextjsTemplate: ProjectTemplate {
        ProjectTemplate(
            name: "Next.js App",
            description: "Full-featured Next.js 14 app with App Router, TypeScript, and Tailwind",
            category: .fullstack,
            icon: "n.square",
            color: "black",
            scaffoldingCommands: [
                "npx create-next-app@latest . --typescript --tailwind --eslint --app --src-dir --import-alias '@/*'"
            ],
            recommendedAgents: [.lead, .qa, .security, .documentation],
            defaultStructure: [
                "src/app/",
                "src/components/",
                "src/lib/",
                "public/"
            ],
            dependencies: ["node", "npm"]
        )
    }

    // MARK: - Vue Template

    private var vueTemplate: ProjectTemplate {
        ProjectTemplate(
            name: "Vue App",
            description: "Vue 3 application with Vite, TypeScript, and Pinia",
            category: .web,
            icon: "v.square",
            color: "green",
            scaffoldingCommands: [
                "npm create vue@latest . -- --typescript --pinia --router --eslint",
                "npm install"
            ],
            recommendedAgents: [.lead, .qa, .documentation],
            defaultStructure: [
                "src/",
                "src/components/",
                "src/views/",
                "src/stores/",
                "src/router/"
            ],
            dependencies: ["node", "npm"]
        )
    }

    // MARK: - Svelte Template

    private var svelteTemplate: ProjectTemplate {
        ProjectTemplate(
            name: "SvelteKit App",
            description: "SvelteKit application with TypeScript and Tailwind",
            category: .fullstack,
            icon: "s.square",
            color: "orange",
            scaffoldingCommands: [
                "npm create svelte@latest . -- --template skeleton --types typescript",
                "npm install",
                "npm install -D tailwindcss postcss autoprefixer",
                "npx tailwindcss init -p"
            ],
            recommendedAgents: [.lead, .qa, .documentation],
            defaultStructure: [
                "src/",
                "src/routes/",
                "src/lib/",
                "static/"
            ],
            dependencies: ["node", "npm"]
        )
    }

    // MARK: - Node Express Template

    private var nodeExpressTemplate: ProjectTemplate {
        ProjectTemplate(
            name: "Express API",
            description: "Node.js REST API with Express, TypeScript, and Prisma",
            category: .backend,
            icon: "server.rack",
            color: "green",
            scaffoldingCommands: [
                "npm init -y",
                "npm install express cors helmet",
                "npm install -D typescript @types/node @types/express ts-node nodemon",
                "npm install prisma @prisma/client",
                "npx tsc --init",
                "npx prisma init"
            ],
            recommendedAgents: [.lead, .qa, .security, .devops, .documentation],
            defaultStructure: [
                "src/",
                "src/routes/",
                "src/controllers/",
                "src/middleware/",
                "src/models/",
                "src/utils/",
                "prisma/"
            ],
            dependencies: ["node", "npm"],
            configFiles: [
                TemplateFile(
                    path: "src/index.ts",
                    content: """
                    import express from 'express';
                    import cors from 'cors';
                    import helmet from 'helmet';

                    const app = express();
                    const PORT = process.env.PORT || 3000;

                    app.use(helmet());
                    app.use(cors());
                    app.use(express.json());

                    app.get('/health', (req, res) => {
                      res.json({ status: 'ok' });
                    });

                    app.listen(PORT, () => {
                      console.log(`Server running on port ${PORT}`);
                    });
                    """
                )
            ]
        )
    }

    // MARK: - FastAPI Template

    private var fastAPITemplate: ProjectTemplate {
        ProjectTemplate(
            name: "FastAPI",
            description: "Python REST API with FastAPI, SQLAlchemy, and Pydantic",
            category: .backend,
            icon: "bolt",
            color: "teal",
            scaffoldingCommands: [
                "python -m venv venv",
                "source venv/bin/activate",
                "pip install fastapi uvicorn sqlalchemy pydantic python-dotenv",
                "pip freeze > requirements.txt"
            ],
            recommendedAgents: [.lead, .qa, .security, .devops, .documentation],
            defaultStructure: [
                "app/",
                "app/api/",
                "app/models/",
                "app/schemas/",
                "app/crud/",
                "app/core/",
                "tests/"
            ],
            dependencies: ["python3", "pip"],
            configFiles: [
                TemplateFile(
                    path: "app/main.py",
                    content: """
                    from fastapi import FastAPI

                    app = FastAPI(title="API", version="1.0.0")

                    @app.get("/health")
                    def health():
                        return {"status": "ok"}
                    """
                )
            ]
        )
    }

    // MARK: - Go API Template

    private var goAPITemplate: ProjectTemplate {
        ProjectTemplate(
            name: "Go API",
            description: "Go REST API with Chi router and SQLC",
            category: .backend,
            icon: "g.square",
            color: "cyan",
            scaffoldingCommands: [
                "go mod init {{PROJECT_NAME}}",
                "go get github.com/go-chi/chi/v5",
                "go get github.com/go-chi/cors"
            ],
            recommendedAgents: [.lead, .qa, .security, .devops, .documentation],
            defaultStructure: [
                "cmd/",
                "cmd/api/",
                "internal/",
                "internal/handlers/",
                "internal/models/",
                "internal/database/",
                "pkg/"
            ],
            dependencies: ["go"],
            configFiles: [
                TemplateFile(
                    path: "cmd/api/main.go",
                    content: """
                    package main

                    import (
                        "log"
                        "net/http"

                        "github.com/go-chi/chi/v5"
                        "github.com/go-chi/chi/v5/middleware"
                    )

                    func main() {
                        r := chi.NewRouter()
                        r.Use(middleware.Logger)
                        r.Use(middleware.Recoverer)

                        r.Get("/health", func(w http.ResponseWriter, r *http.Request) {
                            w.Write([]byte(`{"status":"ok"}`))
                        })

                        log.Println("Server starting on :3000")
                        http.ListenAndServe(":3000", r)
                    }
                    """
                )
            ]
        )
    }

    // MARK: - Rust Actix Template

    private var rustActixTemplate: ProjectTemplate {
        ProjectTemplate(
            name: "Rust Actix API",
            description: "Rust REST API with Actix-web and SQLx",
            category: .backend,
            icon: "gearshape.2",
            color: "orange",
            scaffoldingCommands: [
                "cargo init",
                "cargo add actix-web actix-rt serde serde_json tokio sqlx"
            ],
            recommendedAgents: [.lead, .qa, .security, .devops, .documentation],
            defaultStructure: [
                "src/",
                "src/handlers/",
                "src/models/",
                "src/db/",
                "migrations/"
            ],
            dependencies: ["cargo", "rustc"]
        )
    }

    // MARK: - Node CLI Template

    private var nodeCLITemplate: ProjectTemplate {
        ProjectTemplate(
            name: "Node CLI Tool",
            description: "Node.js CLI application with Commander and TypeScript",
            category: .cli,
            icon: "terminal",
            color: "green",
            scaffoldingCommands: [
                "npm init -y",
                "npm install commander chalk inquirer",
                "npm install -D typescript @types/node ts-node",
                "npx tsc --init"
            ],
            recommendedAgents: [.lead, .qa, .documentation],
            defaultStructure: [
                "src/",
                "src/commands/",
                "src/utils/",
                "bin/"
            ],
            dependencies: ["node", "npm"],
            configFiles: [
                TemplateFile(
                    path: "src/index.ts",
                    content: """
                    #!/usr/bin/env node
                    import { Command } from 'commander';

                    const program = new Command();

                    program
                      .name('cli')
                      .description('A CLI tool')
                      .version('1.0.0');

                    program
                      .command('hello')
                      .description('Say hello')
                      .argument('<name>', 'name to greet')
                      .action((name) => {
                        console.log(`Hello, ${name}!`);
                      });

                    program.parse();
                    """
                )
            ]
        )
    }

    // MARK: - Python CLI Template

    private var pythonCLITemplate: ProjectTemplate {
        ProjectTemplate(
            name: "Python CLI Tool",
            description: "Python CLI application with Click and Rich",
            category: .cli,
            icon: "terminal",
            color: "yellow",
            scaffoldingCommands: [
                "python -m venv venv",
                "source venv/bin/activate",
                "pip install click rich",
                "pip freeze > requirements.txt"
            ],
            recommendedAgents: [.lead, .qa, .documentation],
            defaultStructure: [
                "src/",
                "src/commands/",
                "tests/"
            ],
            dependencies: ["python3", "pip"],
            configFiles: [
                TemplateFile(
                    path: "src/main.py",
                    content: """
                    import click
                    from rich import print

                    @click.group()
                    def cli():
                        \"\"\"A CLI tool.\"\"\"
                        pass

                    @cli.command()
                    @click.argument('name')
                    def hello(name):
                        \"\"\"Say hello to NAME.\"\"\"
                        print(f"[green]Hello, {name}![/green]")

                    if __name__ == '__main__':
                        cli()
                    """
                )
            ]
        )
    }

    // MARK: - Rust CLI Template

    private var rustCLITemplate: ProjectTemplate {
        ProjectTemplate(
            name: "Rust CLI Tool",
            description: "Rust CLI application with Clap",
            category: .cli,
            icon: "terminal",
            color: "orange",
            scaffoldingCommands: [
                "cargo init",
                "cargo add clap --features derive"
            ],
            recommendedAgents: [.lead, .qa, .documentation],
            defaultStructure: [
                "src/",
                "src/commands/"
            ],
            dependencies: ["cargo", "rustc"],
            configFiles: [
                TemplateFile(
                    path: "src/main.rs",
                    content: """
                    use clap::{Parser, Subcommand};

                    #[derive(Parser)]
                    #[command(name = "cli")]
                    #[command(about = "A CLI tool", long_about = None)]
                    struct Cli {
                        #[command(subcommand)]
                        command: Commands,
                    }

                    #[derive(Subcommand)]
                    enum Commands {
                        /// Say hello
                        Hello { name: String },
                    }

                    fn main() {
                        let cli = Cli::parse();

                        match cli.command {
                            Commands::Hello { name } => {
                                println!("Hello, {}!", name);
                            }
                        }
                    }
                    """
                )
            ]
        )
    }

    // MARK: - React Native Template

    private var reactNativeTemplate: ProjectTemplate {
        ProjectTemplate(
            name: "React Native App",
            description: "React Native app with Expo, TypeScript, and NativeWind",
            category: .mobile,
            icon: "iphone",
            color: "blue",
            scaffoldingCommands: [
                "npx create-expo-app . --template expo-template-blank-typescript",
                "npm install nativewind",
                "npm install -D tailwindcss"
            ],
            recommendedAgents: [.lead, .qa, .security, .documentation],
            defaultStructure: [
                "app/",
                "components/",
                "hooks/",
                "utils/",
                "assets/"
            ],
            dependencies: ["node", "npm", "expo-cli"]
        )
    }

    // MARK: - Flutter Template

    private var flutterTemplate: ProjectTemplate {
        ProjectTemplate(
            name: "Flutter App",
            description: "Flutter application with Provider state management",
            category: .mobile,
            icon: "iphone",
            color: "cyan",
            scaffoldingCommands: [
                "flutter create --org com.example .",
                "flutter pub add provider",
                "flutter pub add go_router"
            ],
            recommendedAgents: [.lead, .qa, .security, .documentation],
            defaultStructure: [
                "lib/",
                "lib/screens/",
                "lib/widgets/",
                "lib/models/",
                "lib/providers/",
                "test/"
            ],
            dependencies: ["flutter", "dart"]
        )
    }

    // MARK: - T3 Stack Template

    private var t3StackTemplate: ProjectTemplate {
        ProjectTemplate(
            name: "T3 Stack",
            description: "Full-stack Next.js with tRPC, Prisma, NextAuth, and Tailwind",
            category: .fullstack,
            icon: "square.stack.3d.up",
            color: "purple",
            scaffoldingCommands: [
                "npm create t3-app@latest . -- --CI --trpc --prisma --nextAuth --tailwind"
            ],
            recommendedAgents: [.lead, .qa, .security, .devops, .documentation],
            defaultStructure: [
                "src/",
                "src/server/",
                "src/pages/",
                "src/components/",
                "prisma/"
            ],
            dependencies: ["node", "npm"]
        )
    }

    // MARK: - MERN Template

    private var mernTemplate: ProjectTemplate {
        ProjectTemplate(
            name: "MERN Stack",
            description: "MongoDB, Express, React, Node.js full-stack app",
            category: .fullstack,
            icon: "square.stack.3d.up",
            color: "green",
            scaffoldingCommands: [
                "mkdir client server",
                "cd client && npm create vite@latest . -- --template react-ts",
                "cd server && npm init -y && npm install express mongoose cors dotenv"
            ],
            recommendedAgents: [.lead, .qa, .security, .devops, .documentation],
            defaultStructure: [
                "client/",
                "client/src/",
                "server/",
                "server/routes/",
                "server/models/",
                "server/controllers/"
            ],
            dependencies: ["node", "npm", "mongodb"]
        )
    }

    // MARK: - NPM Package Template

    private var npmPackageTemplate: ProjectTemplate {
        ProjectTemplate(
            name: "NPM Package",
            description: "TypeScript NPM package with Vitest and semantic-release",
            category: .library,
            icon: "shippingbox",
            color: "red",
            scaffoldingCommands: [
                "npm init -y",
                "npm install -D typescript vitest @types/node tsup",
                "npx tsc --init"
            ],
            recommendedAgents: [.lead, .qa, .documentation],
            defaultStructure: [
                "src/",
                "src/index.ts",
                "tests/",
                "dist/"
            ],
            dependencies: ["node", "npm"],
            configFiles: [
                TemplateFile(
                    path: "tsconfig.json",
                    content: """
                    {
                      "compilerOptions": {
                        "target": "ES2020",
                        "module": "ESNext",
                        "moduleResolution": "node",
                        "declaration": true,
                        "outDir": "./dist",
                        "strict": true,
                        "esModuleInterop": true
                      },
                      "include": ["src"],
                      "exclude": ["node_modules", "dist"]
                    }
                    """
                )
            ]
        )
    }

    // MARK: - Python Package Template

    private var pythonPackageTemplate: ProjectTemplate {
        ProjectTemplate(
            name: "Python Package",
            description: "Python package with Poetry, pytest, and type hints",
            category: .library,
            icon: "shippingbox",
            color: "yellow",
            scaffoldingCommands: [
                "poetry init --no-interaction",
                "poetry add --dev pytest pytest-cov mypy black",
                "mkdir src tests"
            ],
            recommendedAgents: [.lead, .qa, .documentation],
            defaultStructure: [
                "src/",
                "src/__init__.py",
                "tests/",
                "tests/__init__.py"
            ],
            dependencies: ["python3", "poetry"]
        )
    }

    // MARK: - Custom Templates

    private func loadCustomTemplates() {
        // Load from UserDefaults or file
        if let data = UserDefaults.standard.data(forKey: "customTemplates"),
           let templates = try? JSONDecoder().decode([ProjectTemplate].self, from: data) {
            customTemplates = templates
        }
    }

    func saveCustomTemplate(_ template: ProjectTemplate) {
        customTemplates.append(template)
        if let data = try? JSONEncoder().encode(customTemplates) {
            UserDefaults.standard.set(data, forKey: "customTemplates")
        }
    }

    func deleteCustomTemplate(_ templateId: UUID) {
        customTemplates.removeAll { $0.id == templateId }
        if let data = try? JSONEncoder().encode(customTemplates) {
            UserDefaults.standard.set(data, forKey: "customTemplates")
        }
    }
}

// MARK: - Template Scaffolder

@MainActor
class TemplateScaffolder: ObservableObject {
    static let shared = TemplateScaffolder()

    @Published var isScaffolding: Bool = false
    @Published var currentStep: String = ""
    @Published var progress: Double = 0.0
    @Published var logs: [String] = []

    private let terminalManager = TerminalManager.shared

    private init() {}

    func scaffold(
        template: ProjectTemplate,
        projectName: String,
        directory: URL,
        completion: @escaping (Result<Void, Error>) -> Void
    ) async {
        isScaffolding = true
        progress = 0.0
        logs = []

        let totalSteps = Double(template.scaffoldingCommands.count + template.defaultStructure.count + template.configFiles.count + 1)
        var completedSteps = 0.0

        do {
            // Step 1: Create directory
            currentStep = "Creating project directory..."
            logs.append("📁 Creating directory: \(directory.path)")
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            completedSteps += 1
            progress = completedSteps / totalSteps

            // Step 2: Create folder structure
            for folder in template.defaultStructure {
                currentStep = "Creating \(folder)..."
                let folderURL = directory.appendingPathComponent(folder)
                try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
                logs.append("📁 Created: \(folder)")
                completedSteps += 1
                progress = completedSteps / totalSteps
            }

            // Step 3: Run scaffolding commands
            for command in template.scaffoldingCommands {
                let processedCommand = command.replacingOccurrences(of: "{{PROJECT_NAME}}", with: projectName)
                currentStep = "Running: \(processedCommand.prefix(50))..."
                logs.append("🔧 Running: \(processedCommand)")

                // Run in terminal
                _ = try await terminalManager.createSession(
                    command: "cd \"\(directory.path)\" && \(processedCommand)",
                    title: "Scaffold: \(template.name)"
                )

                // Wait a bit for command to complete (simplified)
                try await Task.sleep(nanoseconds: 2_000_000_000)

                completedSteps += 1
                progress = completedSteps / totalSteps
            }

            // Step 4: Create config files
            for configFile in template.configFiles {
                currentStep = "Creating \(configFile.path)..."
                let fileURL = directory.appendingPathComponent(configFile.path)

                // Create parent directories if needed
                let parentDir = fileURL.deletingLastPathComponent()
                try FileManager.default.createDirectory(at: parentDir, withIntermediateDirectories: true)

                try configFile.content.write(to: fileURL, atomically: true, encoding: .utf8)
                logs.append("📄 Created: \(configFile.path)")
                completedSteps += 1
                progress = completedSteps / totalSteps
            }

            currentStep = "Complete!"
            logs.append("✅ Scaffolding complete!")
            isScaffolding = false
            completion(.success(()))

        } catch {
            currentStep = "Failed: \(error.localizedDescription)"
            logs.append("❌ Error: \(error.localizedDescription)")
            isScaffolding = false
            completion(.failure(error))
        }
    }

    func checkDependencies(_ template: ProjectTemplate) -> [DependencyStatus] {
        template.dependencies.map { dependency in
            let isInstalled = checkDependency(dependency)
            return DependencyStatus(name: dependency, isInstalled: isInstalled)
        }
    }

    private func checkDependency(_ name: String) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/which")
        process.arguments = [name]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe

        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus == 0
        } catch {
            return false
        }
    }
}

struct DependencyStatus: Identifiable {
    let id = UUID()
    let name: String
    let isInstalled: Bool
}

// MARK: - Template Workflow

struct TemplateWorkflow: Identifiable, Codable {
    let id: UUID
    let name: String
    let description: String
    let template: ProjectTemplate
    let agentSequence: [AgentWorkflowStep]

    init(
        id: UUID = UUID(),
        name: String,
        description: String,
        template: ProjectTemplate,
        agentSequence: [AgentWorkflowStep]
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.template = template
        self.agentSequence = agentSequence
    }
}

struct AgentWorkflowStep: Identifiable, Codable, Hashable {
    let id: UUID
    let agentType: AgentType
    let task: String
    let dependsOn: [UUID]
    let maxIterations: Int

    init(
        id: UUID = UUID(),
        agentType: AgentType,
        task: String,
        dependsOn: [UUID] = [],
        maxIterations: Int = 50
    ) {
        self.id = id
        self.agentType = agentType
        self.task = task
        self.dependsOn = dependsOn
        self.maxIterations = maxIterations
    }
}

// MARK: - Pre-built Workflows

extension TemplateRegistry {
    var standardWebWorkflow: TemplateWorkflow {
        let leadStep = AgentWorkflowStep(
            agentType: .lead,
            task: "Implement the core features and components"
        )

        let qaStep = AgentWorkflowStep(
            agentType: .qa,
            task: "Write comprehensive tests and ensure code quality",
            dependsOn: [leadStep.id]
        )

        let securityStep = AgentWorkflowStep(
            agentType: .security,
            task: "Audit for security vulnerabilities",
            dependsOn: [leadStep.id]
        )

        let docsStep = AgentWorkflowStep(
            agentType: .documentation,
            task: "Generate README and API documentation",
            dependsOn: [leadStep.id, qaStep.id]
        )

        return TemplateWorkflow(
            name: "Standard Web Development",
            description: "Full development cycle with testing and documentation",
            template: reactTemplate,
            agentSequence: [leadStep, qaStep, securityStep, docsStep]
        )
    }

    var apiDevelopmentWorkflow: TemplateWorkflow {
        let leadStep = AgentWorkflowStep(
            agentType: .lead,
            task: "Implement API endpoints and business logic"
        )

        let qaStep = AgentWorkflowStep(
            agentType: .qa,
            task: "Write integration tests and load tests",
            dependsOn: [leadStep.id]
        )

        let securityStep = AgentWorkflowStep(
            agentType: .security,
            task: "Security audit: auth, injection, rate limiting",
            dependsOn: [leadStep.id]
        )

        let devopsStep = AgentWorkflowStep(
            agentType: .devops,
            task: "Set up CI/CD pipeline and Docker configuration",
            dependsOn: [qaStep.id, securityStep.id]
        )

        let docsStep = AgentWorkflowStep(
            agentType: .documentation,
            task: "Generate OpenAPI docs and deployment guide",
            dependsOn: [leadStep.id]
        )

        return TemplateWorkflow(
            name: "API Development Pipeline",
            description: "Complete API development with security and deployment",
            template: nodeExpressTemplate,
            agentSequence: [leadStep, qaStep, securityStep, devopsStep, docsStep]
        )
    }
}
