FROM ruby:3.4.7-alpine3.22

RUN apk update && apk upgrade && \
    apk add --no-cache \
        build-base \
        clang \
        gdb \
        bash \
        git \
        libc-dev \
        linux-headers \
        tzdata && \
    rm -rf /var/cache/apk/*

RUN gem update \
    && gem install jekyll bundler \
    && gem cleanup

# avoids "dubious ownership" git errors when /project is a bind-mounted volume
RUN git config --global --add safe.directory /project

RUN mkdir /project
WORKDIR /project

EXPOSE 4000

# podman build -t jekyll-dev .
# podman run -it --name jekyll-dev-server -v ${PWD}:/project -p 4000:4000 jekyll-dev sh
# podman run -it --network=host --name jekyll-dev-server -v ${PWD}:/project jekyll-dev sh

# bundle install
# bundle exec jekyll serve --force_polling --port=4000 --host=0.0.0.0
# bundle exec jekyll serve --force_polling --port=4000 --host=0.0.0.0 --draft
