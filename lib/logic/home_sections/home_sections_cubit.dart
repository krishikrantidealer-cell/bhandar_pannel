import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/bhandar_repository.dart';

typedef Section = Map<String, dynamic>;

class HomeSectionsCubit extends Cubit<
    ({int revision, List<Section>? sections, bool busy, String? error})> {
  HomeSectionsCubit(this.repository)
      : super((revision: 0, sections: null, busy: false, error: null));

  final BhandarRepository repository;

  Future<void> load() => _request(repository.getHomeLayout);

  void edit(List<Section> sections) {
    emit((
      revision: state.revision,
      sections: sections,
      busy: false,
      error: null
    ));
  }

  Future<void> publish() => _request(() => repository.saveHomeLayout({
        'revision': state.revision,
        'sections': state.sections,
      }));

  Future<void> _request(Future<Map<String, dynamic>> Function() action) async {
    if (state.busy) return;
    final previous = state;
    emit((
      revision: previous.revision,
      sections: previous.sections,
      busy: true,
      error: null
    ));
    try {
      final data = await action();
      final sections = (data['sections'] as List)
          .map((row) => Section.from(row as Map))
          .toList();
      if (!isClosed) {
        emit((
          revision: data['revision'] as int,
          sections: sections,
          busy: false,
          error: null
        ));
      }
    } catch (error) {
      if (!isClosed) {
        emit((
          revision: previous.revision,
          sections: previous.sections,
          busy: false,
          error: error.toString()
        ));
      }
    }
  }
}
