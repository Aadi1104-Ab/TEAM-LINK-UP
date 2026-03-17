import { motion } from 'framer-motion'
import { CheckCircle2, MessageCircle, Shield, UserPlus, Users, type LucideIcon } from 'lucide-react'
import { Link, Navigate } from 'react-router-dom'
import HeroParticleField from '@/components/landing/HeroParticleField'
import { useAuthStore } from '@/store/authStore'

type FeatureProps = {
  title: string
  desc: string
  icon: LucideIcon
  iconClass: string
}

type StepProps = {
  number: string
  title: string
  desc: string
}

type TeamCardProps = {
  name: string
  desc: string
}

const featureItems: FeatureProps[] = [
  {
    title: 'Team Management',
    desc: 'Create and manage teams of 3-4 members with automatic PBL rule enforcement.',
    icon: Users,
    iconClass: 'from-sky-500 to-cyan-400',
  },
  {
    title: 'Smart Recruitment',
    desc: 'Post openings, review applications, and find the perfect teammates.',
    icon: UserPlus,
    iconClass: 'from-fuchsia-500 to-pink-400',
  },
  {
    title: 'Built-in Messaging',
    desc: 'DM, team chats, and recruitment discussions all in one place.',
    icon: MessageCircle,
    iconClass: 'from-emerald-500 to-teal-400',
  },
  {
    title: 'Privacy First',
    desc: 'No phone sharing. Your contact information stays private and secure.',
    icon: Shield,
    iconClass: 'from-orange-500 to-rose-500',
  },
]

export function LandingPage() {
  const { user } = useAuthStore()

  if (user) {
    return <Navigate to="/dashboard" replace />
  }

  return (
    <div className="relative overflow-hidden bg-[#0b0b0f] text-white">
      <div className="pointer-events-none absolute -left-20 top-24 h-72 w-72 rounded-full bg-orange-500/15 blur-3xl" />
      <div className="pointer-events-none absolute -right-16 top-[30%] h-80 w-80 rounded-full bg-blue-500/15 blur-3xl" />

      <section className="relative flex min-h-screen items-center justify-center overflow-hidden px-6 text-center sm:px-10">
        <div className="pointer-events-none absolute inset-0">
          <HeroParticleField />
        </div>
        <img
          src="https://images.unsplash.com/photo-1531297484001-80022131f5a1?auto=format&fit=crop&w=1800&q=80"
          alt="Students collaborating with laptops"
          className="absolute h-full w-full object-cover"
        />
        <div className="absolute inset-0 bg-black/75" />
        <div className="pointer-events-none absolute -top-24 left-1/2 h-80 w-80 -translate-x-1/2 rounded-full bg-orange-500/20 blur-3xl" />

        <motion.div
          initial={{ opacity: 0, y: 40 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.7 }}
          className="relative z-10 mx-auto max-w-3xl rounded-2xl border border-white/10 bg-black/25 px-6 py-10 backdrop-blur-sm sm:px-10"
        >
          <h1 className="text-4xl font-bold leading-tight sm:text-5xl md:text-6xl">
            Find Your Perfect
            <span className="text-orange-400"> PBL Team </span>
            at GEU
          </h1>

          <p className="mx-auto mt-6 max-w-2xl text-base text-gray-300 sm:text-lg">
            Connect with talented Graphic Era University students, showcase your skills, and build amazing projects together.
          </p>

          <div className="mt-8 flex flex-wrap justify-center gap-4">
            <Link
              to="/signup"
              className="rounded-lg bg-orange-500 px-6 py-3 font-semibold text-white transition hover:scale-105 hover:bg-orange-600"
            >
              Get Started
            </Link>
            <Link
              to="/login"
              className="rounded-lg border border-white/20 px-6 py-3 font-semibold text-white transition hover:bg-white/10"
            >
              Sign In
            </Link>
          </div>
        </motion.div>
      </section>

      <section className="relative z-10 bg-[#0e0f12] px-6 py-20 sm:px-10">
        <div className="mx-auto max-w-6xl text-center">
          <h2 className="text-3xl font-bold sm:text-4xl">Everything You Need</h2>
          <p className="mx-auto mt-4 max-w-2xl text-gray-400">
            Built with modern features to make team finding effortless
          </p>

          <div className="mt-12 grid gap-6 md:grid-cols-2 xl:grid-cols-4">
            {featureItems.map((feature) => (
              <Feature
                key={feature.title}
                title={feature.title}
                desc={feature.desc}
                icon={feature.icon}
                iconClass={feature.iconClass}
              />
            ))}
          </div>
        </div>
      </section>

      <section className="relative z-10 bg-[#111111cc] px-6 py-20 backdrop-blur-[2px] sm:px-10">
        <div className="mx-auto max-w-6xl text-center">
          <h2 className="text-3xl font-bold sm:text-4xl">How It Works</h2>
          <p className="mt-4 text-gray-400">Get started in minutes</p>

          <div className="mx-auto mt-12 max-w-4xl space-y-6 text-left">
            <Step
              number="1"
              title="Sign Up & Verify"
              desc="Create an account and verify your GEU email to unlock all features"
            />
            <Step
              number="2"
              title="Build Your Profile"
              desc="Add your skills, year, section, and optional GitHub/LinkedIn profiles"
            />
            <Step
              number="3"
              title="Find Your Team"
              desc="Browse recruitment posts, apply to teams, or create your own team"
            />
            <Step
              number="4"
              title="Collaborate & Succeed"
              desc="Use built-in messaging to coordinate and build amazing projects together"
            />
          </div>
        </div>
      </section>

      <section className="relative z-10 px-6 py-20 sm:px-10">
        <div className="mx-auto max-w-6xl text-center">
          <h2 className="text-3xl font-bold sm:text-4xl">Trending Teams</h2>
          <div className="mt-12 grid gap-6 md:grid-cols-3">
            <TeamCard name="AI Innovators" desc="Machine learning PBL team" />
            <TeamCard name="Web Builders" desc="Full stack development team" />
            <TeamCard name="Data Scientists" desc="Data analysis projects" />
          </div>
        </div>
      </section>

      <section className="relative z-10 bg-gradient-to-r from-[#0a6aa1] to-[#6b3cbf] px-6 py-20 text-center sm:px-10">
        <h2 className="text-3xl font-bold sm:text-4xl">Ready to Build Your Dream Team?</h2>
        <p className="mx-auto mt-4 max-w-2xl text-gray-100">Join hundreds of GEU students already using LinkUp.</p>
        <Link
          to="/signup"
          className="mt-8 inline-block rounded-lg bg-black px-8 py-4 font-semibold text-white transition hover:scale-105"
        >
          Create Free Account -&gt;
        </Link>
      </section>

      <footer className="relative z-10 px-6 py-10 text-center text-gray-400 sm:px-10">
        <p>© 2026 LinkUp GEU</p>
        <p className="mt-2 text-sm">Built for Graphic Era University students</p>
      </footer>
    </div>
  )
}

function Feature({ title, desc, icon: Icon, iconClass }: FeatureProps) {
  return (
    <motion.div
      whileHover={{ scale: 1.04, y: -5 }}
      className="rounded-2xl border border-white/10 bg-[#121317] p-8 text-center shadow-[0_10px_30px_rgba(0,0,0,0.35)] backdrop-blur-md"
    >
      <div className={`mx-auto flex h-12 w-12 items-center justify-center rounded-xl bg-gradient-to-br ${iconClass}`}>
        <Icon className="h-6 w-6 text-white" />
      </div>
      <h3 className="mt-5 text-3xl font-semibold leading-none tracking-tight text-white">{title}</h3>
      <p className="mt-4 text-sm leading-7 text-gray-400">{desc}</p>
    </motion.div>
  )
}

function Step({ number, title, desc }: StepProps) {
  return (
    <motion.div
      whileHover={{ scale: 1.01, y: -2 }}
      className="flex items-start gap-6 rounded-3xl border border-blue-900/50 bg-gradient-to-r from-[#0a1635]/95 via-[#09122a]/95 to-[#101f46]/95 px-6 py-7 shadow-[0_20px_40px_rgba(3,10,28,0.5)]"
    >
      <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-full bg-[#0f234f] text-3xl font-bold leading-none text-white shadow-[inset_0_0_0_1px_rgba(255,255,255,0.04)]">
        {number}
      </div>
      <div>
        <div className="flex items-center gap-2">
          <h3 className="text-3xl font-semibold leading-none text-white">{title}</h3>
          <CheckCircle2 className="h-4 w-4 text-emerald-400" />
        </div>
        <p className="mt-3 text-sm text-slate-300">{desc}</p>
      </div>
    </motion.div>
  )
}

function TeamCard({ name, desc }: TeamCardProps) {
  return (
    <motion.div
      whileHover={{ scale: 1.05 }}
      className="rounded-xl border border-white/10 bg-[#141414] p-6 text-left"
    >
      <h3 className="text-xl font-semibold">{name}</h3>
      <p className="mt-2 text-gray-400">{desc}</p>
      <Link to="/teams" className="mt-4 inline-block text-orange-400 transition hover:text-orange-300">
        View Team -&gt;
      </Link>
    </motion.div>
  )
}

export default LandingPage
