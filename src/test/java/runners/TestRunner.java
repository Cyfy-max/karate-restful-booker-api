package runners;

import com.intuit.karate.junit5.Karate;

/**
 * JUnit 5 entry point for the whole suite.
 *
 * <p>Every feature file below {@code classpath:features} is picked up
 * automatically. The helpers in {@code classpath:helpers} live outside that
 * folder on purpose, they are only executed through {@code call} and
 * {@code callonce} and are therefore not part of the run.</p>
 *
 * <p>Run everything:</p>
 * <pre>mvn test</pre>
 *
 * <p>Run against another environment:</p>
 * <pre>mvn test -Dkarate.env=qa</pre>
 *
 * <p>Run a subset of the suite by tag:</p>
 * <pre>mvn test -Dtags=@smoke</pre>
 * <pre>mvn test -Dtags=@smoke,@negative</pre>
 *
 * <p>Scenarios are executed in parallel, see
 * {@code src/test/resources/junit-platform.properties}.</p>
 */
class TestRunner {

    @Karate.Test
    Karate testAll() {
        // the environment name is matched against the value based tags
        // (@env=local), so it always has to be set, not only when it is
        // passed explicitly on the command line
        if (System.getProperty("karate.env") == null) {
            System.setProperty("karate.env", "dev");
        }
        String tags = System.getProperty("tags", "");
        Karate karate = Karate.run("classpath:features");
        if (!tags.isBlank()) {
            karate.tags(tags);
        }
        return karate;
    }
}
