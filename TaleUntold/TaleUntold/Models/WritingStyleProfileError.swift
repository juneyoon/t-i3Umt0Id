import Foundation

enum WritingStyleProfileError: LocalizedError, Equatable {
    case limitReached(max: Int)
    case invalidDisplayName
    case invalidEntryLabel
    case invalidPurposeSummary
    case invalidHomeTitle
    case duplicateBuiltInProfile
    case profileNotFound
    case archivedProfileCannotBeActivated
    case malformedStoredData
    case persistenceFailure

    var errorDescription: String? {
        switch self {
        case .limitReached(let max):
            return L(AppLanguageStore.current, "You can save up to \(max) custom styles.", "사용자 스타일은 최대 \(max)개까지 저장할 수 있습니다.", "Vous pouvez enregistrer jusqu’à \(max) styles personnalisés.", "Puedes guardar hasta \(max) estilos personalizados.", "Puoi salvare fino a \(max) stili personalizzati.", "最多可保存 \(max) 个自定义风格。", "आप अधिकतम \(max) कस्टम स्टाइल सहेज सकते हैं।", "カスタムスタイルは最大\(max)件まで保存できます。")
        case .invalidDisplayName:
            return LC("Style name is required and must be 30 characters or fewer.", "스타일 이름은 필수이며 30자 이하여야 합니다.", "Le nom du style est requis et doit contenir 30 caractères ou moins.", "El nombre del estilo es obligatorio y debe tener 30 caracteres o menos.", "Il nome dello stile è obbligatorio e deve avere massimo 30 caratteri.", "风格名称为必填项，且不能超过 30 个字符。", "स्टाइल नाम आवश्यक है और 30 अक्षरों या उससे कम होना चाहिए।", "スタイル名は必須で、30文字以内で入力してください。")
        case .invalidEntryLabel:
            return LC("Entry label is required and must be 20 characters or fewer.", "기록 라벨은 필수이며 20자 이하여야 합니다.", "Le libellé d’entrée est requis et doit contenir 20 caractères ou moins.", "La etiqueta de entrada es obligatoria y debe tener 20 caracteres o menos.", "L’etichetta della voce è obbligatoria e deve avere massimo 20 caratteri.", "记录标签为必填项，且不能超过 20 个字符。", "प्रविष्टि लेबल आवश्यक है और 20 अक्षरों या उससे कम होना चाहिए।", "記録ラベルは必須で、20文字以内で入力してください。")
        case .invalidPurposeSummary:
            return LC("Purpose summary must be 120 characters or fewer.", "용도 설명은 120자 이하여야 합니다.", "Le résumé de l’objectif doit contenir 120 caractères ou moins.", "El resumen del propósito debe tener 120 caracteres o menos.", "Il riepilogo dello scopo deve avere massimo 120 caratteri.", "用途说明不能超过 120 个字符。", "उद्देश्य सारांश 120 अक्षरों या उससे कम होना चाहिए।", "目的の説明は120文字以内で入力してください。")
        case .invalidHomeTitle:
            return LC("Home title must be 40 characters or fewer.", "홈 제목은 40자 이하여야 합니다.", "Le titre d’accueil doit contenir 40 caractères ou moins.", "El título de inicio debe tener 40 caracteres o menos.", "Il titolo Home deve avere massimo 40 caratteri.", "首页标题不能超过 40 个字符。", "होम शीर्षक 40 अक्षरों या उससे कम होना चाहिए।", "ホームタイトルは40文字以内で入力してください。")
        case .duplicateBuiltInProfile:
            return LC("Built-in profiles cannot be replaced.", "기본 프로필은 교체할 수 없습니다.", "Les profils intégrés ne peuvent pas être remplacés.", "Los perfiles integrados no se pueden reemplazar.", "I profili integrati non possono essere sostituiti.", "内置配置不能被替换。", "बिल्ट-इन प्रोफाइल बदले नहीं जा सकते।", "標準プロファイルは置き換えできません。")
        case .profileNotFound:
            return LC("The selected style could not be found.", "선택한 스타일을 찾을 수 없습니다.", "Le style sélectionné est introuvable.", "No se pudo encontrar el estilo seleccionado.", "Impossibile trovare lo stile selezionato.", "找不到所选风格。", "चुनी गई शैली नहीं मिली।", "選択したスタイルが見つかりません。")
        case .archivedProfileCannotBeActivated:
            return LC("This style could not be loaded. The app switched to the matching built-in style.", "이 스타일을 불러올 수 없어, 앱이 일치하는 기본 스타일로 전환했습니다.", "Ce style n’a pas pu être chargé. L’app a basculé sur le style intégré correspondant.", "No se pudo cargar este estilo. La app cambió al estilo integrado correspondiente.", "Questo stile non può essere caricato. L’app è passata allo stile integrato corrispondente.", "无法加载该风格，应用已切换为对应的内置风格。", "यह शैली लोड नहीं हो सकी। ऐप मिलते-जुलते बिल्ट-इन स्टाइल पर स्विच हो गया।", "このスタイルを読み込めなかったため、対応する標準スタイルに切り替えました。")
        case .malformedStoredData:
            return LC("This style could not be loaded. The app switched to the matching built-in style.", "이 스타일을 불러올 수 없어, 앱이 일치하는 기본 스타일로 전환했습니다.", "Ce style n’a pas pu être chargé. L’app a basculé sur le style intégré correspondant.", "No se pudo cargar este estilo. La app cambió al estilo integrado correspondiente.", "Questo stile non può essere caricato. L’app è passata allo stile integrato corrispondente.", "无法加载该风格，应用已切换为对应的内置风格。", "यह शैली लोड नहीं हो सकी। ऐप मिलते-जुलते बिल्ट-इन स्टाइल पर स्विच हो गया।", "このスタイルを読み込めなかったため、対応する標準スタイルに切り替えました。")
        case .persistenceFailure:
            return LC("Changes could not be saved. Please try again.", "변경 사항을 저장할 수 없습니다. 다시 시도해 주세요.", "Les modifications n’ont pas pu être enregistrées. Veuillez réessayer.", "No se pudieron guardar los cambios. Inténtalo de nuevo.", "Impossibile salvare le modifiche. Riprova.", "无法保存更改，请重试。", "परिवर्तन सहेजे नहीं जा सके। कृपया फिर से प्रयास करें।", "変更を保存できませんでした。もう一度お試しください。")
        }
    }
}
