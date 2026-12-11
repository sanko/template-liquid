use v5.40;
use experimental qw[class];
#
class Template::Liquid::Context v2.0.0 {
    field $scopes : param = [];
    field $file_system : reader : param = undef;
    ADJUST {
        $scopes = [ {} ] unless @$scopes;
    }

    method set ( $key, $value ) {
        $scopes->[0]{$key} = $value;
    }

    method resolve ($expr) {
        return undef unless defined $expr;
        $expr =~ s/^\s+|\s+$//g;
        return $1        if $expr =~ /^"(.*)"$/s || $expr =~ /^'(.*)'$/s;
        return $expr + 0 if $expr =~ /^-?\d+(?:\.\d+)?$/;
        return true      if $expr eq 'true';
        return false     if $expr eq 'false';
        return undef     if $expr eq 'nil' || $expr eq 'null';
        my @parts = split /\./, $expr;
        my $root  = shift @parts;
        my $val;
        my $found = false;

        for my $scope ( reverse @$scopes ) {
            if ( exists $scope->{$root} ) {
                $val   = $scope->{$root};
                $found = true;
                last;
            }
        }
        return undef unless $found;
        for my $part (@parts) {
            return undef unless defined $val;
            if ( ref $val eq 'HASH' && exists $val->{$part} ) {
                $val = $val->{$part};
            }
            elsif ( ref $val eq 'ARRAY' && $part =~ /^\d+$/ && $part < @$val ) {
                $val = $val->[$part];
            }
            else {
                return undef;
            }
        }
        return $val;
    }
    method push_scope ( $scope = {} ) { push @$scopes, $scope }
    method pop_scope                  { pop @$scopes }

    # Factory method creating a completely isolated context for {% render %}
    method new_isolated_child ( $child_assigns = {} ) {
        return Template::Liquid::Context->new( scopes => [$child_assigns], file_system => $file_system );
    }
};
#
1;
