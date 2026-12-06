use strict;
use warnings;
use lib qw[../../lib ../../blib/lib];
use Test::More;
use Template::Liquid;

# raw parsed its body as a document and printed the tags back, so a tag
# that did not parse died, a block tag lost what it held, and an unknown tag
# vanished. Its body is text up to the first {% endraw %}, as in Ruby Liquid.
sub render { Template::Liquid->parse(shift)->render(a => 'A') }
is render('{% raw %}{% if %}{% endraw %}'), '{% if %}',
    'a tag that does not parse';
is render('x{% raw %} {% if a %}b{% endif %} {% endraw %}y'),
    'x {% if a %}b{% endif %} y', 'a block tag and what it holds';
is render('{% raw %}{% for i in (1..3) %}{{ i }}{% endfor %}{% endraw %}'),
    '{% for i in (1..3) %}{{ i }}{% endfor %}', 'a loop';
is render('{% raw %}{% unknown %}{% endraw %}'), '{% unknown %}',
    'an unknown tag';
is render('{% raw %}{{ a | upcase }}{% endraw %}'), '{{ a | upcase }}',
    'a variable';
is render('{% raw %}{% endrawx %}z{% endraw %}'), '{% endrawx %}z',
    'only endraw itself ends it';
is render('a {%- raw -%}  {{ x }}  {%- endraw -%} b'), 'a{{ x }}b',
    'whitespace control on raw and endraw';
is render('{% raw %}a{% endraw %}{{ 1 | plus: 1 }}{% raw %}b{% endraw %}'),
    'a2b', 'Liquid between two raw blocks still runs';
is render('{% raw %} Foobar {% invalid {% endraw %}'), ' Foobar {% invalid ',
    'a partial tag just before endraw, as in Ruby Liquid';
is render('{% raw %}{% a  {%- endraw -%}  y'), '{% ay',
    'and a dashed endraw after one';
is render('{% raw %}a{% raw %}b{% endraw %}c{% endraw %}'), 'a{% raw %}bc',
    'a raw inside a raw ends at the first endraw';
is render('{% if a %}{% raw %}{% endif %}{% endraw %}{% endif %}'),
    '{% endif %}', 'raw inside a block tag';
is render('{% raw %}never closed'), 'never closed',
    'an unclosed raw runs to the end, as other unclosed blocks do';
{
    my @warnings;
    local $SIG{__WARN__} = sub { push @warnings, @_ };
    Template::Liquid->parse("a\n{% raw %}\n\n\n{% endraw %}\n{% bogus %}");
    like "@warnings", qr/Unknown tag: \{% bogus %\}.*\(at line 6, /s,
        'an error after a raw block names its line';
}
done_testing;
