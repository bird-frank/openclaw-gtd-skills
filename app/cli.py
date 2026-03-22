import click

import app


@click.group()
@click.version_option(version=app.__version__)
def main():
    pass


if __name__ == "__main__":
    main()
