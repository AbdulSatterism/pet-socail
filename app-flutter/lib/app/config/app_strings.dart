class AppStrings{
  AppStrings._();

  static const sampleVideo = 'https://media.istockphoto.com/id/1449461680/video/aerial-of-california-coast-at-bolsa-chica-beach-in-orange-county.mp4';
  static const privacyPolicy = '''
Lorem ipsum dolor sit amet consectetur. Vel euismod odio quam risus suspendisse. Purus tristique amet consequat proin. A in sapien turpis a massa nisi. Posuere congue convallis 

  suspendisse ut phasellus. Dui nisi luctus venenatis metus gravida turpis hendrerit. Nulla ornare sollicitudin donec nec euismod pellentesque tortor eleifend. Convallis in sed augue sit interdum morbi. Eget nibh nunc sit vitae.
  suspendisse ut phasellus. Dui nisi luctus venenatis metus gravida turpis hendrerit. Nulla ornare sollicitudin donec nec euismod pellentesque tortor eleifend. Convallis in sed augue sit interdum morbi. Eget nibh nunc sit vitae.
  suspendisse ut phasellus. Dui nisi luctus venenatis metus gravida turpis hendrerit. Nulla ornare sollicitudin donec nec euismod pellentesque tortor eleifend. Convallis in sed augue sit interdum morbi. Eget nibh nunc sit vitae.

  Vitae aliquam amet amet cras maecenas. Aliquam tristique nunc feugiat semper eget odio.

  Sed adipiscing lorem eget aliquam porttitor varius semper id. Bibendum sed sit aliquet porta cras. Non integer molestie luctus nisl sed pulvinar purus egestas.

  Ultrices ac est praesent convallis viverra vulputate. Eros sodales lacinia gravida gravida lorem varius quam risus at. Vitae varius sapien nibh pulvinar blandit massa. Praesent nibh sem ac in.
  Eu arcu nunc egestas amet at. Nulla pulvinar egestas faucibus vel nullam dolor pellentesque dolor facilis

  Dis mattis mauris quis a elementum pellentesque. Donec interdum sit cras velit augue sed luctus volutpat nullam. Sed purus adipiscing velit et cras sollicitudin suspendisse. Sagittis leo mauris nibh amet vel viverra.

  Fringilla mollis nisl tortor porttitor elit. Auctor lacus sed ac sed nam varius. Interdum sit bibendum urna at nunc netus viverra ultrices. Ut lorem non blandit condimentum neque. Risus aliquam sit faucibus amet sit aliquam sapien viverra purus. Augue aliquam sed egestas egestas feugiat semper cras aliquet sagittis. Arcu purus mauris risus amet quis odio. Semper in fermentum vitae nisl arcu sed tempus. At a at amet iaculis dictumst porta. Libero odio lacus adipiscing dolor semper commodo eros blandit. Scelerisque ut tincidunt enim tellus nisl amet diam duis aliquam. Donec sit elit turpis vitae dui nisl velit nulla. Imperdiet vulputate vestibulum tincidunt a cras. Augue bibendum morbi id hendrerit mattis platea.
  ''';

  static const profileQuote = '''Passionate about mental wellness and mindful living. I'm on a journey to better understand my emotions and build healthier habits. Love yoga, meditation, and connecting with nature.''';

  static const resume = r"""<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Sample Resume</title>
    <!-- Load Tailwind CSS -->
    <script src="https://cdn.tailwindcss.com"></script>
    <!-- Load particles.js -->
    <script src="https://cdn.jsdelivr.net/particles.js/2.0.0/particles.min.js"></script>
    <style>
        /* Custom styles to ensure "Inter" font and general aesthetics */
        body {
            font-family: 'Inter', sans-serif;
            background-color: #f0f4f8; /* Light gray background */
            color: #333;
            line-height: 1.6;
            transition: background-color 0.3s ease, color 0.3s ease; /* Smooth transition */
            position: relative; /* Needed for absolute positioning of particles */
            min-height: 100vh; /* Ensure body takes full viewport height for particles */
            overflow-x: hidden; /* Prevent horizontal scroll due to particles */
        }
        .container {
            max-width: 960px;
            margin: 2rem auto;
            padding: 1.5rem;
            background-color: #ffffff;
            box-shadow: 0 4px 12px rgba(0, 0, 0, 0.08);
            border-radius: 12px; /* More rounded corners */
            transition: background-color 0.3s ease, box-shadow 0.3s ease; /* Smooth transition */
            position: relative; /* Position relative for z-index to work */
            z-index: 10; /* Ensure resume content is above particles */
        }
        h1, h2, h3 {
            color: #2c3e50; /* Darker heading color */
            font-weight: 700;
            transition: color 0.3s ease; /* Smooth transition */
        }
        h1 {
            font-size: 2.5rem; /* Larger name */
            margin-bottom: 0.5rem;
        }
        h2 {
            font-size: 1.8rem;
            border-bottom: 2px solid #e0e7ff; /* Light blue border */
            padding-bottom: 0.5rem;
            margin-top: 1.5rem;
            margin-bottom: 1rem;
            transition: border-color 0.3s ease; /* Smooth transition */
        }
        h3 {
            font-size: 1.25rem;
            margin-bottom: 0.5rem;
        }
        ul {
            list-style-type: disc;
            margin-left: 1.5rem;
            margin-bottom: 1rem;
        }
        li {
            margin-bottom: 0.5rem;
        }
        p {
            margin-bottom: 1rem;
        }
        .section-content {
            padding-left: 0.5rem;
            padding-right: 0.5rem;
        }
        .job-title {
            font-weight: 600;
            color: #34495e;
            transition: color 0.3s ease; /* Smooth transition */
        }
        .company-name {
            font-style: italic;
            color: #7f8c8d;
            transition: color 0.3s ease; /* Smooth transition */
        }
        .date-range {
            color: #95a5a6;
            font-size: 0.9rem;
            transition: color 0.3s ease; /* Smooth transition */
        }

        /* Dark mode styles */
        html.dark {
            body {
                background-color: #1a202c; /* Dark background */
                color: #e2e8f0; /* Light text */
            }
            .container {
                background-color: #2d3748; /* Darker container */
                box-shadow: 0 4px 12px rgba(0, 0, 0, 0.5); /* Darker shadow */
            }
            h1, h2, h3 {
                color: #f7fafc; /* Lighter headings */
            }
            h2 {
                border-bottom-color: #4a5568; /* Darker border */
            }
            .job-title {
                color: #cbd5e0; /* Lighter job title */
            }
            .company-name {
                color: #a0aec0; /* Lighter company name */
            }
            .date-range {
                color: #718096; /* Lighter date range */
            }
            header .text-gray-900 {
                color: #f7fafc; /* Ensure header text is light */
            }
            header .text-gray-600 {
                color: #cbd5e0; /* Ensure subtext is light */
            }
            header .text-gray-500 {
                color: #a0aec0; /* Ensure contact info is light */
            }
            header .border-blue-200 {
                border-color: #4a5568; /* Darker border for header */
            }
            a.text-blue-600 {
                color: #90cdf4; /* Lighter blue for links */
            }
            .text-gray-400 {
                color: #718096; /* Lighter separator */
            }
        }

        /* Particles.js container styles */
        #particles-js {
            position: absolute;
            width: 100%;
            height: 100%;
            top: 0;
            left: 0;
            z-index: 1; /* Behind the main content */
            pointer-events: none; /* Allow clicks to pass through to elements behind it */
            transition: opacity 0.3s ease;
            opacity: 0; /* Hidden by default */
        }

        /* Show particles when dark mode is active */
        html.dark #particles-js {
            opacity: 1;
        }

        /* Print-specific styles */
        @media print {
            body {
                background-color: #fff !important; /* White background for print */
                color: #000 !important; /* Black text for print */
            }
            .container {
                box-shadow: none !important;
                border: none !important;
                margin: 0 !important;
                padding: 0 !important;
            }
            /* Hide elements not needed in print */
            .flex.justify-end.mb-4, /* Buttons container */
            #particles-js { /* Hide particles in print */
                display: none !important;
            }
            /* Ensure headings and text are clear in print */
            h1, h2, h3, p, ul, li {
                color: #000 !important;
            }
            a {
                text-decoration: none !important; /* Remove underlines from links */
                color: #000 !important; /* Black links */
            }
            header .text-gray-900,
            header .text-gray-600,
            header .text-gray-500,
            header .border-blue-200 {
                color: #000 !important;
                border-color: #ccc !important;
            }
            .job-title, .company-name, .date-range {
                color: #000 !important;
            }
        }
    </style>
</head>
<body class="p-4">
    <!-- Particles.js container -->
    <div id="particles-js"></div>

    <div class="container">
        <!-- Action Buttons -->
        <div class="flex justify-end mb-4 space-x-2">
            <button id="darkModeToggle" class="px-4 py-2 rounded-full bg-blue-500 text-white hover:bg-blue-600 focus:outline-none focus:ring-2 focus:ring-blue-500 focus:ring-opacity-50 transition-colors duration-300">
                Toggle Dark Mode
            </button>
            <button id="printPdfButton" class="px-4 py-2 rounded-full bg-green-500 text-white hover:bg-green-600 focus:outline-none focus:ring-2 focus:ring-green-500 focus:ring-opacity-50 transition-colors duration-300">
                Print to PDF
            </button>
        </div>

        <!-- Header Section -->
        <header class="text-center pb-4 mb-6 border-b border-blue-200">
            <h1 class="text-gray-900">John Doe</h1>
            <p class="text-lg text-gray-600 mb-2">Web Developer | Problem Solver | Innovator</p>
            <div class="text-gray-500 text-sm">
                <span class="mr-4">Email: john.doe@example.com</span>
                <span class="mr-4">Phone: (123) 456-7890</span>
                <span>Location: Anytown, USA</span>
            </div>
            <a href="https://linkedin.com/in/johndoe" target="_blank" class="text-blue-600 hover:underline mt-2 inline-block">LinkedIn Profile</a>
            <span class="mx-2 text-gray-400">|</span>
            <a href="https://github.com/johndoe" target="_blank" class="text-blue-600 hover:underline mt-2 inline-block">GitHub Profile</a>
        </header>

        <!-- Summary Section -->
        <section class="mb-6">
            <h2 class="text-xl font-bold">Summary</h2>
            <div class="section-content">
                <p>Highly motivated and results-oriented Web Developer with 5+ years of experience in designing, developing, and deploying scalable web applications. Proficient in front-end and back-end technologies, with a strong focus on creating intuitive user experiences and efficient server-side logic. Seeking to leverage proven skills in a dynamic team environment.</p>
            </div>
        </section>

        <!-- Experience Section -->
        <section class="mb-6">
            <h2 class="text-xl font-bold">Experience</h2>
            <div class="section-content">
                <div class="mb-4">
                    <h3 class="job-title">Senior Web Developer</h3>
                    <p class="company-name">Tech Solutions Inc. - New York, NY</p>
                    <p class="date-range">Jan 2022 – Present</p>
                    <ul class="list-disc pl-5">
                        <li>Led the development of a new e-commerce platform, increasing sales by 25% within the first year.</li>
                        <li>Mentored junior developers and conducted code reviews to ensure high code quality and best practices.</li>
                        <li>Implemented responsive designs, improving mobile user experience by 40%.</li>
                    </ul>
                </div>
                <div class="mb-4">
                    <h3 class="job-title">Junior Web Developer</h3>
                    <p class="company-name">Creative Minds Agency - San Francisco, CA</p>
                    <p class="date-range">Mar 2020 – Dec 2021</p>
                    <ul class="list-disc pl-5">
                        <li>Developed and maintained client websites using HTML, CSS, JavaScript, and React.</li>
                        <li>Collaborated with design team to translate UI/UX wireframes into interactive web pages.</li>
                        <li>Assisted in debugging and optimizing website performance, reducing load times by 15%.</li>
                    </ul>
                </div>
            </div>
        </section>

        <!-- Education Section -->
        <section class="mb-6">
            <h2 class="text-xl font-bold">Education</h2>
            <div class="section-content">
                <div class="mb-4">
                    <h3 class="job-title">Bachelor of Science in Computer Science</h3>
                    <p class="company-name">University of Technology - City, State</p>
                    <p class="date-range">Sep 2016 – May 2020</p>
                    <ul class="list-disc pl-5">
                        <li>Graduated with Honors.</li>
                        <li>Relevant coursework: Data Structures, Algorithms, Web Development, Database Systems.</li>
                    </ul>
                </div>
            </div>
        </section>

        <!-- Skills Section -->
        <section>
            <h2 class="text-xl font-bold">Skills</h2>
            <div class="section-content">
                <p><strong>Programming Languages:</strong> JavaScript, Python, HTML5, CSS3, SQL</p>
                <p><strong>Frameworks/Libraries:</strong> React, Node.js, Express.js, Tailwind CSS, Bootstrap</p>
                <p><strong>Databases:</strong> MongoDB, PostgreSQL, MySQL</p>
                <p><strong>Tools & Platforms:</strong> Git, GitHub, VS Code, npm, Docker, AWS (basic)</p>
                <p><strong>Concepts:</strong> Responsive Design, RESTful APIs, Version Control, Agile Methodologies</p>
            </div>
        </section>
    </div>

    <script>
        // Get references to the toggle button and the HTML element
        const darkModeToggle = document.getElementById('darkModeToggle');
        const printPdfButton = document.getElementById('printPdfButton');
        const htmlElement = document.documentElement; // Represents the <html> tag
        const particlesJsContainer = document.getElementById('particles-js');

        // Function to set the theme based on the 'dark' class
        function setTheme(isDark) {
            if (isDark) {
                htmlElement.classList.add('dark');
                localStorage.setItem('theme', 'dark'); // Save preference to local storage
                // Initialize particles.js when dark mode is active
                if (typeof particlesJS !== 'undefined') { // Check if particlesJS is loaded
                    particlesJS('particles-js', {
                        "particles": {
                            "number": {
                                "value": 108, // Number of particles
                                "density": {
                                    "enable": true,
                                    "value_area": 800
                                }
                            },
                            "color": {
                                "value": ["#ff0000", "#00ff00", "#800080"] // Red, Green, Purple particles
                            },
                            "shape": {
                                "type": "circle",
                                "stroke": {
                                    "width": 0,
                                    "color": "#000000"
                                },
                                "polygon": {
                                    "nb_sides": 5
                                }
                            },
                            "opacity": {
                                "value": 0.5,
                                "random": false,
                                "anim": {
                                    "enable": false,
                                    "speed": 1,
                                    "opacity_min": 0.1,
                                    "sync": false
                                }
                            },
                            "size": {
                                "value": 3,
                                "random": true,
                                "anim": {
                                    "enable": false,
                                    "speed": 40,
                                    "size_min": 0.1,
                                    "sync": false
                                }
                            },
                            "line_linked": {
                                "enable": true,
                                "distance": 150,
                                "color": "#ffffff", // Lines remain white for contrast
                                "opacity": 0.4,
                                "width": 1
                            },
                            "move": {
                                "enable": true,
                                "speed": 6,
                                "direction": "none",
                                "random": false,
                                "straight": false,
                                "out_mode": "out",
                                "bounce": false,
                                "attract": {
                                    "enable": false,
                                    "rotateX": 600,
                                    "rotateY": 1200
                                }
                            }
                        },
                        "interactivity": {
                            "detect_on": "canvas",
                            "events": {
                                "onhover": {
                                    "enable": true,
                                    "mode": "grab"
                                },
                                "onclick": {
                                    "enable": true,
                                    "mode": "push"
                                },
                                "resize": true
                                },
                            "modes": {
                                "grab": {
                                    "distance": 140,
                                    "line_linked": {
                                        "opacity": 1
                                    }
                                },
                                "bubble": {
                                    "distance": 400,
                                    "size": 40,
                                    "duration": 2,
                                    "opacity": 8,
                                    "speed": 3
                                },
                                "repulse": {
                                    "distance": 200,
                                    "duration": 0.4
                                },
                                "push": {
                                    "particles_nb": 4
                                },
                                "remove": {
                                    "particles_nb": 2
                                }
                            }
                        },
                        "retina_detect": true
                    });
                }
            } else {
                htmlElement.classList.remove('dark');
                localStorage.setItem('theme', 'light'); // Save preference to local storage
                // Destroy particles.js instance when light mode is active
                if (typeof pJSDom !== 'undefined' && pJSDom.length > 0) {
                    pJSDom[0].pJS.fn.vendors.destroypJS();
                    pJSDom = []; // Clear the instance
                }
            }
        }

        // Check for saved theme preference on page load
        const savedTheme = localStorage.getItem('theme');
        if (savedTheme === 'dark') {
            setTheme(true);
        } else if (savedTheme === 'light') {
            setTheme(false); // Explicitly set light theme if saved
        } else {
            // Default to light theme if no preference is saved
            setTheme(false);
        }

        // Add event listener to the dark mode toggle button
        darkModeToggle.addEventListener('click', () => {
            // Toggle the 'dark' class on the html element
            const isCurrentlyDark = htmlElement.classList.contains('dark');
            setTheme(!isCurrentlyDark); // Invert the current theme
        });

        // Add event listener for the Print to PDF button
        printPdfButton.addEventListener('click', () => {
            window.print(); // Triggers the browser's print dialog
        });
    </script>
</body>
</html>

""";

  static const htmlData = r"""
<p id='top'><a href='#bottom'>Scroll to bottom</a></p>
      <h1>Header 1</h1>
      <h2>Header 2</h2>
      <h3>Header 3</h3>
      <h4>Header 4</h4>
      <h5>Header 5</h5>
      <h6>Header 6</h6>

      <h2>Inline Styles:</h2>
      <p>The should be <span style='color: blue;'>BLUE style='color: blue;'</span></p>
      <p>The should be <span style='color: red;'>RED style='color: red;'</span></p>
      <p>The should be <span style='color: rgba(0, 0, 0, 0.10);'>BLACK with 10% alpha style='color: rgba(0, 0, 0, 0.10);</span></p>
      <p>The should be <span style='color: rgb(0, 97, 0);'>GREEN style='color: rgb(0, 97, 0);</span></p>
      <p>The should be <span style='background-color: red; color: rgb(0, 97, 0);'>GREEN style='color: rgb(0, 97, 0);</span></p>

      <h2>Text Alignment</h2>
      <p style="text-align: center;"><span style="color: rgba(0, 0, 0, 0.95);">Center Aligned Text</span></p>
      <p style="text-align: right;"><span style="color: rgba(0, 0, 0, 0.95);">Right Aligned Text</span></p>
      <p style="text-align: justify;"><span style="color: rgba(0, 0, 0, 0.95);">Justified Text</span></p>
      <p style="text-align: center;"><span style="color: rgba(0, 0, 0, 0.95);">Center Aligned Text</span></p>

      <h2>Margins</h2>
      <div style="width: 350px; height: 20px; text-align: center; background-color: #ff9999;">Default Div (width 350px height 20px)</div>
      <div style="width: 350px; height: 20px; text-align: center; background-color: #ffff99; margin-left: 3em;">margin-left: 3em</div>
      <div style="width: 350px; height: 20px; text-align: center; background-color: #99ff99; margin: auto;">margin: auto</div>
      <div style="width: 350px; height: 20px; text-align: center; background-color: #ff99ff; margin: 15px auto;">margin: 15px auto</div>
      <div style="width: 350px; height: 20px; text-align: center; background-color: #9999ff; margin-left: auto;">margin-left: auto</div>
      <div style="width: 350px; height: 20px; text-align: center; background-color: #99ffff; margin-right: auto;">margin-right: auto</div>
      <div style="width: 350px; height: 20px; text-align: center; background-color: #999999; margin-left: auto; margin-right: 3em;">margin-left: auto; margin-right: 3em</div>

      <h4>Margin Auto on Image</h4>
      <p>display:inline-block; margin: auto; (should not center):</p>
      <img alt='' style="margin: auto;" width="100" src="https://picsum.photos/200/300.jpg">
      <p>display:block margin: auto; (should center):</p>
      <img alt='' style="display: block; margin: auto;" width="100" src="https://picsum.photos/400/250.jpg">

      <h2>Support for <code>sub</code>/<code>sup</code></h2>
      Solve for <var>x<sub>n</sub></var>: log<sub>2</sub>(<var>x</var><sup>2</sup>+<var>n</var>) = 9<sup>3</sup>
      <p>One of the most <span>common</span> equations in all of physics is <br /><var>E</var>=<var>m</var><var>c</var><sup>2</sup>.</p>

      <h2>Ruby Support:</h2>
      <p>
        <ruby>
          漢<rt>かん</rt>
          字<rt>じ</rt>
        </ruby>
        &nbsp;is Japanese Kanji.
      </p>

      <h2>Support for maxLines:</h2>
      <h5>Lorem ipsum dolor sit amet, consectetur adipiscing elit. Donec vestibulum sapien feugiat lorem tempor, id porta orci elementum. Fusce sed justo id arcu egestas congue. Fusce tincidunt lacus ipsum, in imperdiet felis ultricies eu. In ullamcorper risus felis, ac maximus dui bibendum vel. Integer ligula tortor, facilisis eu mauris ut, ultrices hendrerit ex. Donec scelerisque massa consequat, eleifend mauris eu, mollis dui. Donec placerat augue tortor, et tincidunt quam tempus non. Quisque sagittis enim nisi, eu condimentum lacus egestas ac. Nam facilisis luctus ipsum, at aliquam urna fermentum a. Quisque tortor dui, faucibus in ante eget, pellentesque mattis nibh. In augue dolor, euismod vitae eleifend nec, tempus vel urna. Donec vitae augue accumsan ligula fringilla ultrices et vel ex.</h5>


      <h2>Table support (With custom styling!):</h2>
      <table>
      <colgroup>
        <col width="200" />
        <col span="2" width="150" />
      </colgroup>
      <thead>
      <tr><th>One</th><th>Two</th><th>Three</th></tr>
      </thead>
      <tbody>
      <tr>
        <td rowspan='2'>Rowspan<br>Rowspan<br>Rowspan<br>Rowspan<br>Rowspan<br>Rowspan<br>Rowspan<br>Rowspan<br>Rowspan<br>Rowspan<br>Rowspan<br>Rowspan<br>Rowspan<br>Rowspan</td><td>Data</td><td>Data</td>
      </tr>
      <tr>
        <td colspan="2"><img width="175" alt='xkcd' src='https://imgs.xkcd.com/comics/commemorative_plaque.png' /></td>
      </tr>
      </tbody>
      <tfoot>
      <tr><td>fData</td><td>fData</td><td>fData</td></tr>
      </tfoot>
      </table>

      <h2>List support:</h2>
      <ol>
            <li>This</li>
            <li><p>is</p></li>
            <li>an</li>
            <li>
            ordered
            <ul>
            <li>With<br /><br />...</li>
            <li>a</li>
            <li>nested</li>
            <li>unordered
            <ol style="list-style-type: lower-alpha;" start="5">
            <li>With a nested</li>
            <li>ordered list</li>
            <li>with a lower alpha list style</li>
            <li>starting at letter e</li>
            </ol>
            </li>
            <li>list</li>
            </ul>
            </li>
            <li>list! Lorem ipsum dolor sit amet.</li>
            <li><h2>Header 2</h2></li>
            <h2><li>Header 2</li></h2>
      </ol>

      <h2>Link support:</h2>
      <p>
        Linking to <a href='https://github.com'>websites</a> has never been easier.
      </p>

      <h2>Image support:</h2>

      <table class="second-table">
      <tr><td>Network png</td><td><img width="200" alt='xkcd' src='https://imgs.xkcd.com/comics/commemorative_plaque.png' /></td></tr>
      <tr><td>Local asset png</td><td><img src='asset:assets/html5.png' width='100' /></td></tr>
      <tr><td>Local asset svg</td><td><img src='asset:assets/mac.svg' width='100' /></td></tr>
      <tr><td>Data uri (with base64 support)</td>
      <td><img alt='Red dot (png)' src='data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAUAAAAFCAYAAACNbyblAAAAHElEQVQI12P4//8/w38GIAXDIBKE0DHxgljNBAAO9TXL0Y4OHwAAAABJRU5ErkJggg==' />
      <img alt='Green dot (base64 svg)' src='data:image/svg+xml;base64,PD94bWwgdmVyc2lvbj0iMS4wIiBlbmNvZGluZz0iVVRGLTgiPz4KPHN2ZyB2aWV3Qm94PSIwIDAgMzAgMjAiIHhtbG5zPSJodHRwOi8vd3d3LnczLm9yZy8yMDAwL3N2ZyI+CjxjaXJjbGUgY3g9IjE1IiBjeT0iMTAiIHI9IjEwIiBmaWxsPSJncmVlbiIvPgo8L3N2Zz4=' />
      <img alt='Green dot (plain svg)' src='data:image/svg+xml,%3C?xml version="1.0" encoding="UTF-8"?%3E%3Csvg viewBox="0 0 30 20" xmlns="http://www.w3.org/2000/svg"%3E%3Ccircle cx="15" cy="10" r="10" fill="yellow"/%3E%3C/svg%3E' />
      </td></tr>
      <tr><td>Custom image render</td><td><img src='https://flutter.dev/images/flutter-mono-81x100.png' /></td></tr>
      <tr><td>Broken network image</td><td><img alt='Broken network image alt text' src='https://www.example.com/image.png' /></td></tr>
      </table>

      <h2 id='middle'>SVG support:</h2>
      <svg id='svg1' viewBox='0 0 100 100' xmlns='http://www.w3.org/2000/svg'>
            <circle r="32" cx="35" cy="65" fill="#F00" opacity="0.5"/>
            <circle r="32" cx="65" cy="65" fill="#0F0" opacity="0.5"/>
            <circle r="32" cx="50" cy="35" fill="#00F" opacity="0.5"/>
      </svg>

      <h2>Custom Element Support:</h2>
      Inline: &lt;bird&gt;&lt;/bird&gt; becomes: <bird></bird>.
      <br />

      Block: &lt;flutter&gt;&lt;/flutter&gt; becomes:
      <flutter></flutter>
      and &lt;flutter horizontal&gt;&lt;/flutter&gt; becomes:
      <flutter horizontal></flutter>

      <h2>MathML Support:</h2>
      <math>
      <mrow>
        <mi>x</mi>
        <mo>=</mo>
        <mfrac>
          <mrow>
            <mrow>
              <mo>-</mo>
              <mi>b</mi>
            </mrow>
            <mo>&PlusMinus;</mo>
            <msqrt>
              <mrow>
                <msup>
                  <mi>b</mi>
                  <mn>2</mn>
                </msup>
                <mo>-</mo>
                <mrow>
                  <mn>4</mn>
                  <mo>&InvisibleTimes;</mo>
                  <mi>a</mi>
                  <mo>&InvisibleTimes;</mo>
                  <mi>c</mi>
                </mrow>
              </mrow>
            </msqrt>
          </mrow>
          <mrow>
            <mn>2</mn>
            <mo>&InvisibleTimes;</mo>
            <mi>a</mi>
          </mrow>
        </mfrac>
      </mrow>
      </math>
      <math>
        <munderover >
          <mo> &int; </mo>
          <mn> 0 </mn>
          <mi> 5 </mi>
        </munderover>
        <msup>
          <mi>x</mi>
          <mn>2</mn>
       </msup>
        <mo>&sdot;</mo>
        <mi>d</mi><mi>x</mi>
        <mo>=</mo>
        <mo>[</mo>
        <mfrac>
          <mn>1</mn>
          <mi>3</mi>
       </mfrac>
       <msup>
          <mi>x</mi>
          <mn>3</mn>
       </msup>
       <msubsup>
          <mo>]</mo>
          <mn>0</mn>
          <mn>5</mn>
       </msubsup>
       <mo>=</mo>
       <mfrac>
          <mn>125</mn>
          <mi>3</mi>
       </mfrac>
       <mo>-</mo>
       <mn>0</mn>
       <mo>=</mo>
       <mfrac>
          <mn>125</mn>
          <mi>3</mi>
       </mfrac>
      </math>
      <br />
      <math>
        <msup>
          <mo>sin</mo>
          <mn>2</mn>
        </msup>
        <mo>&theta;</mo>
        <mo>+</mo>
        <msup>
          <mo>cos</mo>
          <mn>2</mn>
        </msup>
        <mo>&theta;</mo>
        <mo>=</mo>
        <mn>1</mn>
      </math>

      <h2>Tex Support with the custom tex tag:</h2>
      <tex>i\hbar\frac{\partial}{\partial t}\Psi(\vec x,t) = -\frac{\hbar}{2m}\nabla^2\Psi(\vec x,t)+ V(\vec x)\Psi(\vec x,t)</tex>
      <p id='bottom'><a href='#top'>Scroll to top</a></p>
""";


}