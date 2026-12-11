use v5.0.0;

package Template::Liquid::FileSystem {
    use experimental 'class';

    class Template::Liquid::FileSystem::Memory {
        field $templates : param = {};
        field %cache;

        method get_template ($name) {
            $name =~ s/^['"]|['"]$//g;
            $name =~ s/\.liquid$//;
            return $cache{$name} if exists $cache{$name};
            die "Liquid FileSystem error: Partial '$name' not found\n" unless exists $templates->{$name};
            my $parsed = Template::Liquid->parse( $templates->{$name} );
            $cache{$name} = $parsed;
            return $parsed;
        }
    }

    class Template::Liquid::FileSystem::Disk {
        field $root : param;
        field %cache;

        method get_template ($name) {
            $name =~ s/^['"]|['"]$//g;
            $name =~ s/\.liquid$//;
            die "Liquid Security Error: Illegal template path '$name'\n" if $name =~ /\.\./;
            return $cache{$name} if exists $cache{$name};
            my $path = "$root/$name.liquid";
            die "Liquid FileSystem error: Template file '$path' not found\n" unless -f $path;
            open my $fh, '<:encoding(UTF-8)', $path or die "Cannot read '$path': $!\n";
            my $source = do { local $/; <$fh> };
            close $fh;
            my $parsed = Template::Liquid->parse($source);
            $cache{$name} = $parsed;
            return $parsed;
        }
    }
};
#
1;
