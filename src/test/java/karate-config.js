/*
 * Global Karate configuration.
 *
 * The active environment is selected with the `karate.env` system property:
 *
 *   mvn test                          -> dev (the public restful-booker)
 *   mvn test -Dkarate.env=qa          -> qa  (the public restful-booker)
 *   mvn test -Dkarate.env=local       -> local (restful-booker on localhost)
 *
 * The environment name is also what the value based tags are matched against,
 * `@env=local` scenarios only run when `karate.env=local` is set.
 *
 * Any value can be overridden from the command line with -D<key>=<value>,
 * which is handy for pointing the suite at another instance:
 *
 *   mvn test -Dkarate.env=local -DbaseUrl=http://localhost:3002
 */

function fn() {

    // a setting can come from a system property (-Dname=value) or from an
    // environment variable, the fallback is used when neither is set
    function resolve(propertyName, environmentName, fallback) {
        var value = karate.properties[propertyName];
        if (!value) {
            try {
                value = Java.type('java.lang.System').getenv(environmentName);
            } catch (e) {
                value = null;
            }
        }
        return value || fallback;
    }

    var environment = karate.env || 'dev';

    var environments = {
        dev: {
            baseUrl: 'https://restful-booker.herokuapp.com',
            requestTimeout: 15000
        },
        qa: {
            baseUrl: 'https://restful-booker.herokuapp.com',
            requestTimeout: 20000
        },
        // a restful-booker instance started locally, it is the only one that
        // accepts booking updates and deletes (the public deployment answers
        // 403 for them), see the README for the setup
        local: {
            baseUrl: 'http://localhost:3002',
            requestTimeout: 15000
        }
    };

    var config = environments[environment] || environments.dev;

    // command line overrides (system properties) win over the environment defaults
    if (karate.properties['baseUrl']) {
        config.baseUrl = karate.properties['baseUrl'];
    }

    karate.configure('connectTimeout', 5000);
    karate.configure('readTimeout', config.requestTimeout);
    karate.configure('charset', 'UTF-8');
    // the service answers 418 "I'm a Teapot" when a request arrives without an
    // Accept header that allows json, so it is configured globally
    karate.configure('headers', { 'Content-Type': 'application/json', 'Accept': 'application/json' });

    // the public instance is periodically slow, give read calls a couple of retries
    karate.configure('retry', { count: 2, interval: 1000, methods: ['get'] });

    // the credentials of the public sandbox, they can be replaced for a
    // private instance without touching the feature files
    var adminUser = resolve('adminUser', 'RESTFUL_BOOKER_USER', 'admin');
    var adminPassword = resolve('adminPassword', 'RESTFUL_BOOKER_PASSWORD', 'password123');

    // the returned map becomes the global configuration of every feature
    return {
        environment: environment,
        baseUrl: config.baseUrl,
        adminUser: adminUser,
        adminPassword: adminPassword,
        bookingUrl: config.baseUrl + '/booking',
        authUrl: config.baseUrl + '/auth'
    };
}
