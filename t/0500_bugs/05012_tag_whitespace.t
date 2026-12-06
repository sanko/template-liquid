use strict;
use warnings;
use lib qw[../../lib ../../blib/lib];
use Test::More;
use Time::HiRes qw[time];
use Template::Liquid;

# $TagMatch and $VarMatch backtracked across whitespace inside a tag, once per
# character: 8,000 spaces took over a second, 40,000 took 30.
my $spaces = ' ' x 8_000;
for my $src ("{{ a${spaces}b }}",
             "{% if a${spaces}== 1 %}y{% endif %}",
             "{% raw %}{% if a${spaces}== 1 %}{% endraw %}"
    )
{   my $start = time;
    local $SIG{__WARN__} = sub { };
    my $out  = eval { Template::Liquid->parse($src)->render(a => 1) };
    my $took = time - $start;
    ok $took < 0.5, sprintf '%s... parses in %.3fs', substr($src, 0, 12),
        $took;
}

# The linear match returns what the regexes captured, quirks included.
for my $token ('{% if a %}',
               '  {%- if a -%}  ',
               '{% %}',
               '{%  %}',
               '{%%}',
               "{% x %}\n",
               "{% x %} \n",
               '{%-%}',
               '{%- -%}'
    )
{   my $want = $token =~ $Template::Liquid::Utility::TagMatch ? $1 : undef;
    is Template::Liquid::Utility::match_tag($token), $want,
        "match_tag '$token'";
}
for my $token ('{{ a }}',
               '  {{- a -}}  ',
               '{{-}}',
               '{{ a -}}}',
               '{{ }}',
               "{{ a }}\n",
               '{{--}}',
               '{{ a }} }}',
               '{{ a - }}'
    )
{   my $want = $token =~ $Template::Liquid::Utility::VarMatch ? $1 : undef;
    is Template::Liquid::Utility::match_var($token), $want,
        "match_var '$token'";
}
done_testing;
