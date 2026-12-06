use strict;
use warnings;
use lib qw[../../lib ../../blib/lib];
use Test::More;
use Time::HiRes qw[time];
use Template::Liquid;

# The tokenizer was one split on a regex that backtracked. Its replacement
# must return the same tokens, quirks included; each expected list here is
# what the 1.0.23 regex returned.
my @cases = (['a {{ b }} c' => ['a ', '{{ b }}', ' c']],
             ['{% if a %}x{% endif %}' =>
                  ['', '{% if a %}', 'x', '{% endif %}']
             ],
             ['a  {%- if a -%}  x  {{- b -}}  y' =>
                  ['a', '  {%- if a -%}  ', 'x', '  {{- b -}}  ', 'y']
             ],
             ['{% %}'                 => ['',   '{% %}']],
             ['{%%}'                  => ['',   '{%', '%}']],
             ['{% %}text{% x %}'      => ['',   '{% %}text{% x %}']],
             ['{{ a -}}}  z'          => ['',   '{{ a -}}', '}  z']],
             ['{{ a }} }}'            => ['',   '{{ a }}',  ' }}']],
             ['{{'                    => ['',   '{{']],
             ['{% if'                 => ['',   '{%', ' if']],
             ['{{-}}'                 => ['',   '{{-}}']],
             ['{%-%}'                 => ['',   '{%-%}']],
             ['x {{ a | f: "}}" }} y' => ['x ', '{{ a | f: "}}', '" }} y']],
);
for my $case (@cases) {
    my ($src, $want) = @$case;
    is_deeply [Template::Liquid::Utility::tokenize($src)], $want,
        "tokenize '$src'";
}

# Unclosed tags took time growing with the square or cube of their length.
# Each of the first three took over two seconds on 1.0.23, small enough that
# a regression fails rather than hangs; the last guards the whitespace
# lookup before a dashed opening.
for my $src ('{%' . (' ' x 1_500),
             '{{ ' x 4_000,
             '{%-' . (" \n" x 750),
             'a' . (' ' x 200_000) . '{%- b -%}'
    )
{   my $start  = time;
    my @tokens = Template::Liquid::Utility::tokenize($src);
    my $took   = time - $start;
    ok $took < 0.5,
        sprintf 'a %d-character unclosed template tokenizes in %.3fs',
        length $src, $took;
    is join('', @tokens), $src, 'and its tokens are the whole input';
}
{

    package Lazy;
    use overload '""' => sub {
        Template::Liquid->parse('{{ h }}')->render(h => 'Hi') . ' {{ x }}!';
        },
        fallback => 1;
}
is_deeply [Template::Liquid::Utility::tokenize(bless {}, 'Lazy')],
    ['Hi ', '{{ x }}', '!'],
    'an object that stringifies, even by parsing a template, tokenizes as its string';
done_testing;
