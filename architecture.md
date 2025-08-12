# Architecture

- MVVM + BLoC
- Repositories abstract data sources (Firebase, local Hive)
- Services encapsulate SDKs (Firebase, notifications, storage)
- Blocs handle state and events
- ViewModels orchestrate UI intent to repository calls (thin in this project)
- Offline-first: Hive caches tasks and queues operations for sync

Data flow:
UI -> Bloc/ViewModel -> Repository -> Service/SDK -> Repository -> Bloc -> UI