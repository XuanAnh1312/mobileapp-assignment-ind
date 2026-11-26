param([Parameter(Mandatory)][string]$BuildProject)

$listPath = Join-Path $BuildProject 'lib/ui/recipes/recipe_list.dart'
$source = [IO.File]::ReadAllText($listPath).Replace("`r`n", "`n")

# Adapt the copied screen to the single-page catalog used in the presentation.
$replacements = @(
    @{
        Before = "    if (searchTextController.text.length < 3) {`n      return emptySliverWidget;`n    }`n"
        After = ''
    }
    @{
        Before = "                      setState(() {`n                        searchTextController.text = '';`n                      });"
        After = "                      searchTextController.clear();`n                      startSearch('');"
    }
    @{
        Before = 'if (!previousSearches.contains(value))'
        After = 'if (value.isNotEmpty && !previousSearches.contains(value))'
    }
    @{
        Before = 'currentSearchList.addAll(query.recipes);'
        After = 'currentSearchList = [...query.recipes];'
    }
    @{
        Before = 'return RecipeDetails(recipe: recipe);'
        After = @'
final saved = ref.read(repositoryProvider).currentRecipes
                .any((item) => item.id == recipe.id);
            return RecipeDetails(recipe: recipe.copyWith(bookmarked: saved));
'@
    }
)

foreach ($change in $replacements) {
    if (!$source.Contains($change.Before)) {
        throw "Khong tim thay doan code Chapter 14 can cap nhat: $($change.Before.Trim())"
    }
    $source = $source.Replace($change.Before, $change.After)
}
[IO.File]::WriteAllText($listPath, $source)

$pubspecPath = Join-Path $BuildProject 'pubspec.yaml'
$pubspec = [IO.File]::ReadAllText($pubspecPath)
$assetLine = '    - assets/recipe_details.json'
if (!$pubspec.Contains($assetLine)) {
    throw 'Khong tim thay muc assets cua Chapter 14.'
}
$pubspec = $pubspec.Replace($assetLine, "$assetLine`n    - assets/presentation_catalog.json")
[IO.File]::WriteAllText($pubspecPath, $pubspec)
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'presentation_catalog.json') -Destination (Join-Path $BuildProject 'assets')
