#
# モジュール 'lazyps' のモジュール マニフェスト
#
# 生成元: cocoalix
#
# 生成日: 2026/12/20
#

@{

# このマニフェストに関連付けられているスクリプト モジュールまたはバイナリ モジュール ファイル。
RootModule = 'lazyps.psm1'

# このモジュールのバージョン番号。
ModuleVersion = '0.3.0'

# サポートされている PSEditions
# CompatiblePSEditions = @()

# このモジュールを一意に識別するために使用される ID
GUID = '0572ea15-da74-43f0-93a3-b4fc1d37a5d6'

# このモジュールの作成者
Author = 'cocoalix'

# このモジュールの会社またはベンダー
CompanyName = 'Unknown'

# このモジュールの著作権に関する声明
Copyright = '(c) cocoalix.All rights reserved.'

# このモジュールによって提供される機能の説明
Description = '`lazyps` is delivery to you that behavior of lazy-load for PowerShell Modules'

# このモジュールで必要な PowerShell エンジンの最小バージョン
PowerShellVersion = '7.7.0'

# このモジュールで必要な PowerShell ホストの名前
# PowerShellHostName = ''

# このモジュールで必要な PowerShell ホストの最小バージョン
# PowerShellHostVersion = ''

# このモジュールで必要な Microsoft .NET Framework の最小バージョン。この前提条件は、PowerShell Desktop エディションでのみ有効です。
# DotNetFrameworkVersion = ''

# このモジュールに必要な共通言語ランタイム (CLR) の最小バージョン。この前提条件は、PowerShell Desktop エディションでのみ有効です。
# ClrVersion = ''

# このモジュールで必要なプロセッサ アーキテクチャ (なし、X86、Amd64)
# ProcessorArchitecture = ''

# このモジュールをインポートする前にグローバル環境にインポートする必要があるモジュール
# RequiredModules = @()

# このモジュールをインポートする前に読み込む必要があるアセンブリ
# RequiredAssemblies = @()

# このモジュールをインポートする前に呼び出し元の環境で実行されるスクリプト ファイル (.ps1)。
# ScriptsToProcess = @()

# このモジュールのインポート時に読み込まれる型ファイル (.ps1xml)
# TypesToProcess = @()

# このモジュールのインポート時に読み込まれるフォーマット ファイル (.ps1xml)
# FormatsToProcess = @()

# RootModule/ModuleToProcess で指定されたモジュールの入れ子になったモジュールとしてインポートするモジュール
# NestedModules = @()

# このモジュールからエクスポートする関数は、最適なパフォーマンスを得るためにワイルドカードを使用せず、エントリを削除しないでください。エクスポートする関数がない場合は空の配列を使用します。
#FunctionsToExport = 'Add-LazyLoad', 'Get-LazyLoad'
FunctionsToExport = @(
    'Add-LazyLoad'
,   'Approve-LazyLoad'
,   'Get-LazyLoad'
,   'Enable-LazyLoad'
,   'Disable-LazyLoad'
,   'Invoke-LazyLoadHook'
,   'Import-LazyLoad'
,   'Export-LazyLoad'
)

# このモジュールからエクスポートするコマンドレットは、最適なパフォーマンスを得るためにワイルドカードを使用せず、エントリを削除しないでください。エクスポートするコマンドレットがない場合は空の配列を使用します。
CmdletsToExport = @(
)

# このモジュールからエクスポートする変数
# VariablesToExport = @()

# このモジュールからエクスポートするエイリアスは、最適なパフォーマンスを得るためにワイルドカードを使用せず、エントリを削除しないでください。エクスポートするエイリアスがない場合は空の配列を使用します。
AliasesToExport = @(
    'addlazy'
,   'getlazy'
)

# このモジュールからエクスポートする DSC リソース
# DscResourcesToExport = @()

# このモジュールでパッケージ化されたすべてのモジュールの一覧
# ModuleList = @()

# このモジュールでパッケージ化されたすべてのファイルの一覧
# FileList = @()

# RootModule/ModuleToProcess で指定されたモジュールに渡す非公開データ。これには、PowerShell で使用される追加のモジュール メタデータを含む PSData ハッシュテーブルも含まれる場合があります。
PrivateData = @{

    PSData = @{

        # このモジュールに適用されるタグ。これらは、オンライン ギャラリーでのモジュール検出に役立ちます。
        Tags = @(
            'module'
        ,   'config'
        ,   'configuration'
        ,   'settings'
        ,   'lazy-load'
        )

        # このモジュールのライセンスの URL。
        # LicenseUri = ''

        # このプロジェクトのメイン Web サイトの URL。
        # ProjectUri = ''

        # このモジュールを表すアイコンの URL。
        # IconUri = ''

        # このモジュールの ReleaseNotes
        # ReleaseNotes = ''

        # このモジュールのプレリリース文字列
        # Prerelease = ''

        # モジュールがインストール/更新/保存に明示的なユーザーの同意を必要とするかどうかを示すフラグ
        # RequireLicenseAcceptance = $false

        # このモジュールの外部依存モジュール
        # ExternalModuleDependencies = @()

    } # PSData ハッシュテーブルの終わり

} # PrivateData ハッシュテーブルの終わり

# このモジュールの HelpInfo の URI
# HelpInfoURI = ''

# このモジュールからエクスポートされたコマンドの既定のプレフィックス。Import-Module -Prefix を使用して既定のプレフィックスをオーバーライドします。
# DefaultCommandPrefix = ''

}

