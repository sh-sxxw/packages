"""Read design values from the audited a_theme snapshot, never execute Dart."""
from pathlib import Path
import re


def split_top(text, separator=','):
    result, start, depth, quote = [], 0, 0, None
    for index, character in enumerate(text):
        if quote:
            if character == quote and (index == 0 or text[index - 1] != '\\'):
                quote = None
        elif character in "'\"":
            quote = character
        elif character in '([{':
            depth += 1
        elif character in ')]}':
            depth -= 1
        elif character == separator and depth == 0:
            result.append(text[start:index].strip())
            start = index + 1
    result.append(text[start:].strip())
    return [entry for entry in result if entry]


def rgba(expression):
    expression = expression.strip().removeprefix('const ').strip()
    literal = re.fullmatch(r'Color\(0x([a-fA-F0-9]{8})\)', expression)
    if literal:
        value = int(literal[1], 16)
        return [(value >> 16) & 255, (value >> 8) & 255, value & 255, (value >> 24) / 255]
    function = re.fullmatch(r'Color\.fromRGBO\((.*?)\)', expression, re.S)
    if function:
        values = [float(value) for value in split_top(function[1])]
        if len(values) != 4:
            raise ValueError(expression)
        return [int(values[0]), int(values[1]), int(values[2]), values[3]]
    raise ValueError(f'Unsupported color expression: {expression}')


def choose(expression, mode):
    expression = expression.strip()
    marker = 'base.brightness == Brightness.dark'
    if not expression.startswith(marker):
        return expression
    parts = split_top(expression[len(marker):].strip().removeprefix('?').strip(), ':')
    if len(parts) != 2:
        raise ValueError(f'Unsupported conditional: {expression}')
    return choose(parts[0 if mode == 'dark' else 1], mode)


SEMANTIC = {
    'background.primary': 'backgroundPage', 'background.secondary': 'backgroundTerm',
    'content.primary': 'contentPrimary', 'content.secondary': 'contentSecondary',
    'content.tertiary': 'contentFaint', 'content.contrast': 'contentContrast',
    'content.disabled': 'contentDisabled', 'content.inverse': 'contentInverse',
    'container.primary': 'backgroundWidget', 'container.primary2': 'backgroundCard',
    'container.secondary': 'backgroundControl', 'container.tertiary': 'backgroundBtn',
    'container.contrast': 'backgroundSeam', 'container.inverse': 'backgroundPopover',
    'container.disable': 'backgroundBtnDisabled', 'container.hover': 'backgroundFloatHover',
    'scrim.scrim': 'backgroundDialog', 'border.primary': 'borderPrimary',
    'border.secondary': 'borderSecondary', 'border.contrast': 'borderCard',
    'border.selected': 'brandDefault', 'brand.normal': 'brandDefault',
    'brand.hover': 'brandDefault', 'functional.green': 'upPositive',
    'functional.greenHover': 'upPositiveHover', 'functional.red': 'downNegative',
    'functional.redHover': 'downNegativeHover',
}


def color_reference(expression, mode):
    expression = choose(expression.strip().rstrip(','), mode)
    if '.withValues(' in expression:
        base, args = expression.split('.withValues(', 1)
        alpha = choose(args.rsplit(')', 1)[0].strip().rstrip(',').removeprefix('alpha:').strip(), mode)
        return f'{color_reference(base, mode)}@{float(alpha):g}'
    if expression.startswith('color('):
        token = choose(expression[6:].rsplit(')', 1)[0].strip().rstrip(','), mode)
        return token.removeprefix('AThemeColorToken.')
    if expression.startswith('p.'):
        return SEMANTIC[expression[2:]]
    if expression in ('faint', 'inverse', 'strong', 'hover'):
        return {'faint': 'contentFaint', 'inverse': 'contentInverse',
                'strong': 'contentStrong', 'hover': 'overlayHover'}[expression]
    if expression == 'Colors.transparent':
        return '#00000000'
    if expression == 'Colors.white':
        return '#ffffff'
    channels = rgba(expression)
    if channels[3] == 1:
        return '#' + ''.join(f'{int(c):02x}' for c in channels[:3])
    return '#' + ''.join(f'{int(c):02x}' for c in channels[:3]) + f'{round(channels[3] * 255):02x}'


def read_reference(directory):
    directory = Path(directory)
    source = (directory / 'lib/src/colors.dart').read_text()
    source = source.split('enum AThemeColorToken {', 1)[1].split('  const AThemeColorToken(', 1)[0].rstrip().rstrip(';')
    colors = {}
    for entry in split_top(source):
        name, arguments = entry.split('(', 1)
        fields = split_top(arguments.rsplit(')', 1)[0])
        colors[name.strip()] = {'css': fields[0].strip("'"), 'dark': rgba(fields[1]), 'light': rgba(fields[2])}
    roles = (directory / 'lib/src/component_colors.dart').read_text().split('enum AComponentColor {', 1)[1].split('}', 1)[0]
    roles = re.findall(r'^\s*(\w+)\s*[,;]', re.sub(r'//[^\n]*', '', roles), re.M)
    mapping = (directory / 'lib/src/default_component_colors.dart').read_text().split('values: {', 1)[1].split('    },', 1)[0]
    mapping = re.sub(r'//[^\n]*', '', mapping)
    components = {}
    for entry in split_top(mapping):
        name, expression = entry.split(':', 1)
        key = name.strip().removeprefix('AComponentColor.')
        components[key] = {mode: color_reference(expression, mode) for mode in ('light', 'dark')}
    if set(roles) != set(components):
        raise ValueError(f'Component roles/mappings differ: {set(roles) ^ set(components)}')
    return colors, {role: components[role] for role in roles}
